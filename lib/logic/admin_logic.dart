import 'package:supabase_flutter/supabase_flutter.dart';

class AdminLogic {
  final _supabase = Supabase.instance.client;

  Future<DashboardStats> cargarEstadisticas() async {
    final roles = await _supabase.from('roles').select('id, nombre');
    final listaRoles = List<Map<String, dynamic>>.from(roles);

    String? rolClienteId;
    String? rolBarberoId;
    for (final r in listaRoles) {
      if (r['nombre'] == 'cliente') rolClienteId = r['id'].toString();
      if (r['nombre'] == 'barbero') rolBarberoId = r['id'].toString();
    }

    final futures = await Future.wait([
      _supabase.from('citas').select('estado'),
      rolClienteId != null
          ? _supabase.from('usuarios').select('id').eq('rol_id', rolClienteId)
          : Future.value(<dynamic>[]),
      rolBarberoId != null
          ? _supabase.from('usuarios').select('id').eq('rol_id', rolBarberoId)
          : Future.value(<dynamic>[]),
      _supabase.from('servicios').select('id'),
      _supabase
          .from('citas')
          .select('''
            id, fecha_hora, estado,
            servicios!citas_servicio_id_fkey(nombre),
            clientes!citas_cliente_id_fkey(
              usuarios!clientes_usuario_id_fkey(nombre_completo)
            ),
            barberos!citas_barbero_id_fkey(
              usuarios!barberos_usuario_id_fkey(nombre_completo)
            )
          ''')
          .order('fecha_hora', ascending: false)
          .limit(5),
    ]);

    final citas = List<Map<String, dynamic>>.from(futures[0] as List);

    return DashboardStats(
      totalCitas: citas.length,
      citasPendientes: citas.where((c) => c['estado'] == 'pendiente').length,
      totalClientes: (futures[1] as List).length,
      totalBarberos: (futures[2] as List).length,
      totalServicios: (futures[3] as List).length,
      citasRecientes: List<Map<String, dynamic>>.from(futures[4] as List),
    );
  }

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
  }) async {
    await _supabase.from('servicios').insert({
      'nombre': nombre,
      'precio': precio,
      'duracion_minutos': duracionMinutos,
      'activo': true,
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

  Future<void> toggleServicio(String id, bool activo) async {
    await _supabase.from('servicios').update({'activo': activo}).eq('id', id);
  }

  Future<void> eliminarServicio(String id) async {
    await _supabase.from('servicios').delete().eq('id', id);
  }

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

  Future<void> cambiarRol({
    required String userId,
    required String rolActualNombre,
  }) async {
    final nuevoNombre = rolActualNombre == 'cliente' ? 'barbero' : 'cliente';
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
    if (nuevoNombre == 'barbero') {
      await _supabase.from('barberos').upsert({
        'usuario_id': userId,
      }, onConflict: 'usuario_id');
    }
  }

  String rolOpuesto(String rolActual) =>
      rolActual == 'cliente' ? 'barbero' : 'cliente';
}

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

class CitaReciente {
  final String id;
  final DateTime fechaHora;
  final String estado;
  final String nombreCliente;
  final String nombreBarbero;
  final String nombreServicio;

  const CitaReciente({
    required this.id,
    required this.fechaHora,
    required this.estado,
    required this.nombreCliente,
    required this.nombreBarbero,
    required this.nombreServicio,
  });

  factory CitaReciente.fromMap(Map<String, dynamic> m) {
    final clienteMap = m['clientes'] as Map<String, dynamic>? ?? {};
    final usuarioCliente =
        clienteMap['usuarios'] as Map<String, dynamic>? ?? {};
    final barberoMap = m['barberos'] as Map<String, dynamic>? ?? {};
    final usuarioBarbero =
        barberoMap['usuarios'] as Map<String, dynamic>? ?? {};
    final servicioMap = m['servicios'] as Map<String, dynamic>? ?? {};
    return CitaReciente(
      id: m['id'].toString(),
      fechaHora: DateTime.parse(m['fecha_hora']).toLocal(),
      estado: m['estado'] ?? 'pendiente',
      nombreCliente: usuarioCliente['nombre_completo'] ?? 'Cliente',
      nombreBarbero: usuarioBarbero['nombre_completo'] ?? 'Barbero',
      nombreServicio: servicioMap['nombre'] ?? 'Servicio',
    );
  }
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
