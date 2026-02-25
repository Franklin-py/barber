import 'package:supabase_flutter/supabase_flutter.dart';

/// Lógica del Barbero adaptada al esquema real:
/// - El barbero tiene usuarios.id pero citas.barbero_id → barberos.id
/// - Hay que resolver: usuarios.id → barberos.id primero
class BarberoLogic {
  final _supabase = Supabase.instance.client;

  String get _usuarioId => _supabase.auth.currentUser!.id;

  // ── PERFIL ────────────────────────────────────────────────────────────────

  Future<PerfilBarbero?> cargarPerfil() async {
    // Join usuarios → barberos para obtener todo en una consulta
    final data = await _supabase
        .from('usuarios')
        .select('''
          nombre_completo, email, telefono,
          barberos!barberos_usuario_id_fkey(id, especialidad, foto_url, rating_promedio)
        ''')
        .eq('id', _usuarioId)
        .maybeSingle();

    if (data == null) return null;
    return PerfilBarbero.fromMap(data);
  }

  /// Obtiene el barberos.id del usuario autenticado (necesario para filtrar citas).
  Future<String?> _obtenerBarberoId() async {
    final data = await _supabase
        .from('barberos')
        .select('id')
        .eq('usuario_id', _usuarioId)
        .maybeSingle();
    return data?['id']?.toString();
  }

  // ── CITAS ─────────────────────────────────────────────────────────────────

  Future<List<CitaBarbero>> cargarCitasHoy() async {
    final barberoId = await _obtenerBarberoId();
    if (barberoId == null) return [];

    final hoy = DateTime.now();
    final inicio = DateTime(hoy.year, hoy.month, hoy.day).toUtc();
    final fin = inicio.add(const Duration(days: 1));

    return _consultarCitas(barberoId: barberoId, desde: inicio, hasta: fin);
  }

  Future<List<CitaBarbero>> cargarCitasFuturas() async {
    final barberoId = await _obtenerBarberoId();
    if (barberoId == null) return [];

    final manana = DateTime.now().add(const Duration(days: 1));
    final inicio = DateTime(manana.year, manana.month, manana.day).toUtc();

    return _consultarCitas(barberoId: barberoId, desde: inicio);
  }

  Future<List<CitaBarbero>> _consultarCitas({
    required String barberoId,
    required DateTime desde,
    DateTime? hasta,
  }) async {
    var query = _supabase
        .from('citas')
        .select('''
          id, fecha_hora, estado, notas,
          servicios!citas_servicio_id_fkey(nombre, precio),
          clientes!citas_cliente_id_fkey(
            id_usuario,
            usuarios!clientes_id_usuario_fkey(nombre_completo, telefono)
          )
        ''')
        .eq('barbero_id', barberoId)
        .gte('fecha_hora', desde.toIso8601String());

    if (hasta != null) {
      query = query.lt('fecha_hora', hasta.toIso8601String());
    }

    final data = await query.order('fecha_hora', ascending: true);
    return List<Map<String, dynamic>>.from(
      data,
    ).map(CitaBarbero.fromMap).toList();
  }

  // ── ESTADÍSTICAS ──────────────────────────────────────────────────────────

  Future<EstadisticasBarbero> cargarEstadisticas() async {
    final barberoId = await _obtenerBarberoId();
    if (barberoId == null) {
      return const EstadisticasBarbero(
        citasHoy: 0,
        citasPendientesHoy: 0,
        ingresosHoy: 0,
        ingresosSemana: 0,
      );
    }

    final ahora = DateTime.now();
    final inicioHoy = DateTime(ahora.year, ahora.month, ahora.day).toUtc();
    final finHoy = inicioHoy.add(const Duration(days: 1));
    final inicioSemana = inicioHoy.subtract(Duration(days: ahora.weekday - 1));
    final finSemana = inicioSemana.add(const Duration(days: 7));

    final results = await Future.wait([
      _supabase
          .from('citas')
          .select('estado, servicios!citas_servicio_id_fkey(precio)')
          .eq('barbero_id', barberoId)
          .gte('fecha_hora', inicioHoy.toIso8601String())
          .lt('fecha_hora', finHoy.toIso8601String()),
      _supabase
          .from('citas')
          .select('estado, servicios!citas_servicio_id_fkey(precio)')
          .eq('barbero_id', barberoId)
          .gte('fecha_hora', inicioSemana.toIso8601String())
          .lt('fecha_hora', finSemana.toIso8601String()),
    ]);

    double sumar(List lista) => lista
        .where(
          (c) => c['estado'] == 'confirmada' || c['estado'] == 'completada',
        )
        .fold(0.0, (sum, c) {
          final p = c['servicios']?['precio'];
          return sum + (p != null ? double.tryParse(p.toString()) ?? 0.0 : 0.0);
        });

    final hoy = List<Map<String, dynamic>>.from(results[0] as List);
    final semana = List<Map<String, dynamic>>.from(results[1] as List);

    return EstadisticasBarbero(
      citasHoy: hoy.length,
      citasPendientesHoy: hoy.where((c) => c['estado'] == 'pendiente').length,
      ingresosHoy: sumar(hoy),
      ingresosSemana: sumar(semana),
    );
  }

  // ── ACCIONES ──────────────────────────────────────────────────────────────

  Future<void> confirmarCita(String citaId) async {
    await _supabase
        .from('citas')
        .update({'estado': 'confirmada'})
        .eq('id', citaId);
  }

  Future<void> cancelarCita(String citaId) async {
    await _supabase
        .from('citas')
        .update({'estado': 'cancelada'})
        .eq('id', citaId);
  }

  // ── HELPERS ───────────────────────────────────────────────────────────────

  static String hora12(DateTime f) {
    int h = f.hour > 12 ? f.hour - 12 : (f.hour == 0 ? 12 : f.hour);
    return '$h:${f.minute.toString().padLeft(2, '0')} ${f.hour >= 12 ? 'PM' : 'AM'}';
  }

  static String fechaCorta(DateTime f) {
    const dias = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
    const meses = [
      'Ene',
      'Feb',
      'Mar',
      'Abr',
      'May',
      'Jun',
      'Jul',
      'Ago',
      'Sep',
      'Oct',
      'Nov',
      'Dic',
    ];
    return '${dias[f.weekday - 1]} ${f.day} ${meses[f.month - 1]}';
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// MODELOS
// ─────────────────────────────────────────────────────────────────────────────

class PerfilBarbero {
  final String nombre;
  final String email;
  final String telefono;
  final String? especialidad;
  final String? fotoUrl;
  final double rating;

  const PerfilBarbero({
    required this.nombre,
    required this.email,
    required this.telefono,
    this.especialidad,
    this.fotoUrl,
    required this.rating,
  });

  factory PerfilBarbero.fromMap(Map<String, dynamic> m) {
    final b = m['barberos'] as Map<String, dynamic>? ?? {};
    return PerfilBarbero(
      nombre: m['nombre_completo'] ?? '',
      email: m['email'] ?? '',
      telefono: m['telefono'] ?? '',
      especialidad: b['especialidad'],
      fotoUrl: b['foto_url'],
      rating: double.tryParse(b['rating_promedio']?.toString() ?? '0') ?? 0.0,
    );
  }

  String get iniciales {
    final partes = nombre.trim().split(' ');
    return partes
        .map((p) => p.isNotEmpty ? p[0] : '')
        .take(2)
        .join()
        .toUpperCase();
  }
}

class CitaBarbero {
  final String id;
  final DateTime fechaHora;
  final String estado;
  final String? notas;
  final String nombreCliente;
  final String telefonoCliente;
  final String nombreServicio;
  final double precioServicio;

  const CitaBarbero({
    required this.id,
    required this.fechaHora,
    required this.estado,
    this.notas,
    required this.nombreCliente,
    required this.telefonoCliente,
    required this.nombreServicio,
    required this.precioServicio,
  });

  factory CitaBarbero.fromMap(Map<String, dynamic> m) {
    // clientes → usuarios para obtener nombre y teléfono
    final clienteMap = m['clientes'] as Map<String, dynamic>? ?? {};
    final usuarioMap = clienteMap['usuarios'] as Map<String, dynamic>? ?? {};
    final servicioMap = m['servicios'] as Map<String, dynamic>? ?? {};

    return CitaBarbero(
      id: m['id'].toString(),
      fechaHora: DateTime.parse(m['fecha_hora']).toLocal(),
      estado: m['estado'] ?? 'pendiente',
      notas: m['notas'],
      nombreCliente: usuarioMap['nombre_completo'] ?? 'Cliente',
      telefonoCliente: usuarioMap['telefono'] ?? '',
      nombreServicio: servicioMap['nombre'] ?? 'Servicio',
      precioServicio:
          double.tryParse(servicioMap['precio']?.toString() ?? '0') ?? 0.0,
    );
  }

  bool get esPendiente => estado == 'pendiente';
  bool get esConfirmada => estado == 'confirmada';
  bool get esCancelada => estado == 'cancelada';
}

class EstadisticasBarbero {
  final int citasHoy;
  final int citasPendientesHoy;
  final double ingresosHoy;
  final double ingresosSemana;

  const EstadisticasBarbero({
    required this.citasHoy,
    required this.citasPendientesHoy,
    required this.ingresosHoy,
    required this.ingresosSemana,
  });
}
