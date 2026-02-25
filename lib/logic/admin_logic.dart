import 'package:supabase_flutter/supabase_flutter.dart';

/// Lógica del panel Admin adaptada al esquema real:
/// - rol_id es UUID → join con roles para filtrar
/// - barberos es tabla separada con usuario_id → join para nombre
class AdminLogic {
  final _supabase = Supabase.instance.client;

  // ── DASHBOARD ─────────────────────────────────────────────────────────────

  Future<DashboardStats> cargarEstadisticas() async {
    // Obtener el UUID del rol 'cliente' y 'barbero' para filtrar
    final roles = await _supabase.from('roles').select('id, nombre');
    final listaRoles = List<Map<String, dynamic>>.from(roles);

    final rolCliente = listaRoles.firstWhere(
      (r) => r['nombre'] == 'cliente',
      orElse: () => {'id': null},
    )['id'];
    final rolBarbero = listaRoles.firstWhere(
      (r) => r['nombre'] == 'barbero',
      orElse: () => {'id': null},
    )['id'];

    final results = await Future.wait([
      _supabase.from('citas').select('estado'),
      if (rolCliente != null)
        _supabase.from('usuarios').select('id').eq('rol_id', rolCliente)
      else
        Future.value([]),
      if (rolBarbero != null)
        _supabase.from('usuarios').select('id').eq('rol_id', rolBarbero)
      else
        Future.value([]),
      _supabase.from('servicios').select('id'),
      _supabase
          .from('citas')
          .select(
            'fecha_hora, estado, clientes!citas_cliente_id_fkey(id_usuario)',
          )
          .order('fecha_hora', ascending: false)
          .limit(5),
    ]);

    final citas = List<Map<String, dynamic>>.from(results[0] as List);

    return DashboardStats(
      totalCitas: citas.length,
      citasPendientes: citas.where((c) => c['estado'] == 'pendiente').length,
      totalClientes: (results[1] as List).length,
      totalBarberos: (results[2] as List).length,
      totalServicios: (results[3] as List).length,
      citasRecientes: List<Map<String, dynamic>>.from(results[4] as List),
    );
  }

  // ── SERVICIOS ─────────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> cargarServicios() async {
    final data = await _supabase
        .from('servicios')
        .select()
        .order('nombre', ascending: true);
    return List<Map<String, dynamic>>.from(data);
  }

  Future<void> crearServicio({
    required String nombre,
    required double precio,
    required int duracionMinutos,
    String? descripcion,
  }) async {
    await _supabase.from('servicios').insert({
      'nombre': nombre,
      'precio': precio,
      'duracion_minutos': duracionMinutos,
    });
  }

  Future<void> actualizarServicio({
    required String id,
    required String nombre,
    required double precio,
    required int duracionMinutos,
  }) async {
    await _supabase
        .from('servicios')
        .update({
          'nombre': nombre,
          'precio': precio,
          'duracion_minutos': duracionMinutos,
        })
        .eq('id', id);
  }

  Future<void> eliminarServicio(String id) async {
    await _supabase.from('servicios').delete().eq('id', id);
  }

  // ── USUARIOS ──────────────────────────────────────────────────────────────

  /// Carga usuarios con su nombre de rol haciendo join con roles.
  Future<List<UsuarioAdmin>> cargarUsuarios() async {
    final data = await _supabase
        .from('usuarios')
        .select(
          'id, nombre_completo, email, rol_id, roles!usuarios_rol_id_fkey(nombre)',
        )
        .order('nombre_completo');

    return List<Map<String, dynamic>>.from(
      data,
    ).map(UsuarioAdmin.fromMap).toList();
  }

  /// Cambia el rol de un usuario buscando el UUID del nuevo rol.
  Future<void> cambiarRol({
    required String userId,
    required String rolActualNombre,
  }) async {
    final nuevoNombre = rolActualNombre == 'cliente' ? 'barbero' : 'cliente';

    // Obtener UUID del nuevo rol
    final rolData = await _supabase
        .from('roles')
        .select('id')
        .eq('nombre', nuevoNombre)
        .maybeSingle();

    if (rolData == null) throw Exception('Rol "$nuevoNombre" no encontrado');

    await _supabase
        .from('usuarios')
        .update({'rol_id': rolData['id']})
        .eq('id', userId);

    // Si se ascendió a barbero, crear registro en tabla barberos si no existe
    if (nuevoNombre == 'barbero') {
      await _supabase.from('barberos').upsert({
        'usuario_id': userId,
      }, onConflict: 'usuario_id');
    }
  }

  String rolOpuesto(String rolActual) =>
      rolActual == 'cliente' ? 'barbero' : 'cliente';
}

// ─────────────────────────────────────────────────────────────────────────────
// MODELOS
// ─────────────────────────────────────────────────────────────────────────────

class DashboardStats {
  final int totalCitas;
  final int citasPendientes;
  final int totalClientes;
  final int totalBarberos;
  final int totalServicios;
  final List<Map<String, dynamic>> citasRecientes;

  const DashboardStats({
    required this.totalCitas,
    required this.citasPendientes,
    required this.totalClientes,
    required this.totalBarberos,
    required this.totalServicios,
    required this.citasRecientes,
  });
}

class UsuarioAdmin {
  final String id;
  final String nombre;
  final String email;
  final String rolId;
  final String rolNombre;

  const UsuarioAdmin({
    required this.id,
    required this.nombre,
    required this.email,
    required this.rolId,
    required this.rolNombre,
  });

  factory UsuarioAdmin.fromMap(Map<String, dynamic> m) {
    final rol = m['roles'] as Map<String, dynamic>? ?? {};
    return UsuarioAdmin(
      id: m['id'].toString(),
      nombre: m['nombre_completo'] ?? '',
      email: m['email'] ?? '',
      rolId: m['rol_id']?.toString() ?? '',
      rolNombre: rol['nombre'] ?? 'cliente',
    );
  }

  bool get esCliente => rolNombre == 'cliente';
  bool get esBarbero => rolNombre == 'barbero';
}
