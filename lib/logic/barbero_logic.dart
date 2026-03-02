import 'package:supabase_flutter/supabase_flutter.dart';

class BarberoLogic {
  final _supabase = Supabase.instance.client;
  String? _barberoIdCache; // Cache para evitar múltiples queries

  String get _usuarioId => _supabase.auth.currentUser!.id;

  // ── PERFIL ────────────────────────────────────────────────────────────────

  Future<PerfilBarbero?> cargarPerfil() async {
    final data = await _supabase
        .from('usuarios')
        .select('''
          nombre_completo, email, telefono,
          barberos!barberos_usuario_id_fkey(id, especialidad, foto_url, biografia, rating_promedio, instagram_url)
        ''')
        .eq('id', _usuarioId)
        .maybeSingle();
    if (data == null) return null;
    return PerfilBarbero.fromMap(data);
  }

  Future<String?> _obtenerBarberoId() async {
    // Cache: evitar múltiples roundtrips en la misma sesión
    if (_barberoIdCache != null) return _barberoIdCache;

    var data = await _supabase
        .from('barberos')
        .select('id')
        .eq('usuario_id', _usuarioId)
        .maybeSingle();

    // Si no tiene registro en barberos, lo creamos automáticamente
    if (data == null) {
      final inserted = await _supabase
          .from('barberos')
          .insert({'usuario_id': _usuarioId})
          .select('id')
          .maybeSingle();
      data = inserted;
    }

    _barberoIdCache = data?['id']?.toString();
    return _barberoIdCache;
  }

  // ── RESEÑAS ───────────────────────────────────────────────────────────────

  /// Carga las reseñas del barbero autenticado con nombre del cliente.
  /// resenas NO tiene barbero_id directo.
  /// Filtramos via JOIN: resenas → citas.barbero_id = barberoId
  Future<List<ReseniaBarbero>> cargarResenias() async {
    final barberoId = await _obtenerBarberoId();
    if (barberoId == null) return [];

    final data = await _supabase
        .from('resenas')
        .select('''
          id, puntuacion, comentario, creado_at,
          citas!resenas_cita_id_fkey(
            barbero_id,
            clientes!citas_cliente_id_fkey(
              usuarios!clientes_usuario_id_fkey(nombre_completo)
            )
          )
        ''')
        .order('creado_at', ascending: false);

    // Filtrar en Dart: solo reseñas cuya cita pertenece a este barbero
    final todas = List<Map<String, dynamic>>.from(data);
    final mias = todas.where((r) {
      final cita = r['citas'] as Map<String, dynamic>? ?? {};
      return cita['barbero_id']?.toString() == barberoId;
    }).toList();

    return mias.map(ReseniaBarbero.fromMap).toList();
  }

  /// Actualiza el rating_promedio calculado en la tabla barberos.
  Future<void> _recalcularRating(String barberoId) async {
    // resenas no tiene barbero_id → navegar via citas
    final citasData = await _supabase
        .from('citas')
        .select('id')
        .eq('barbero_id', barberoId);
    final citaIds = List<Map<String, dynamic>>.from(
      citasData,
    ).map((c) => c['id'].toString()).toList();
    if (citaIds.isEmpty) return;

    final resenasData = await _supabase
        .from('resenas')
        .select('puntuacion')
        .inFilter('cita_id', citaIds);

    final lista = List<Map<String, dynamic>>.from(resenasData);
    if (lista.isEmpty) return;

    final promedio =
        lista
            .map((r) => (r['puntuacion'] as num).toDouble())
            .reduce((a, b) => a + b) /
        lista.length;

    await _supabase
        .from('barberos')
        .update({'rating_promedio': double.parse(promedio.toStringAsFixed(2))})
        .eq('id', barberoId);
  }

  // ── ACTUALIZAR PERFIL ─────────────────────────────────────────────────────

  Future<String?> actualizarPerfil({
    String? especialidad,
    String? biografia,
    String? instagramUrl,
    String? fotoUrl,
    String? telefono,
  }) async {
    try {
      final barberoId = await _obtenerBarberoId();
      if (barberoId == null) return 'No se encontró tu perfil';

      final update = <String, dynamic>{};
      if (especialidad != null) update['especialidad'] = especialidad;
      if (biografia != null) update['biografia'] = biografia;
      if (instagramUrl != null) update['instagram_url'] = instagramUrl;
      if (fotoUrl != null) update['foto_url'] = fotoUrl;

      if (update.isNotEmpty) {
        await _supabase.from('barberos').update(update).eq('id', barberoId);
      }

      // Actualizar teléfono en usuarios
      if (telefono != null) {
        await _supabase
            .from('usuarios')
            .update({'telefono': telefono})
            .eq('id', _usuarioId);
      }

      // Limpiar cache para forzar recarga del perfil
      _barberoIdCache = null;
      return null; // éxito
    } catch (e) {
      return 'Error al guardar: $e';
    }
  }

  // ── CITAS ─────────────────────────────────────────────────────────────────

  Future<List<CitaBarbero>> cargarCitasHoy() async {
    final barberoId = await _obtenerBarberoId();
    if (barberoId == null) return [];

    final hoy = DateTime.now();
    // Desde hace 7 días (00:00 local) hasta fin de hoy (23:59 local)
    final hace7 = hoy.subtract(const Duration(days: 7));
    final inicioLocal = DateTime(hace7.year, hace7.month, hace7.day, 0, 0, 0);
    final finLocal = DateTime(hoy.year, hoy.month, hoy.day, 23, 59, 59);
    final inicio = inicioLocal.toUtc();
    final fin = finLocal.toUtc();

    return _consultarCitas(barberoId: barberoId, desde: inicio, hasta: fin);
  }

  Future<List<CitaBarbero>> cargarCitasFuturas() async {
    final barberoId = await _obtenerBarberoId();
    if (barberoId == null) return [];

    final hoy = DateTime.now();
    // Desde mañana a las 00:00 LOCAL
    final manana = DateTime(hoy.year, hoy.month, hoy.day + 1, 0, 0, 0);
    final inicio = manana.toUtc();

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
            usuario_id,
            usuarios!clientes_usuario_id_fkey(nombre_completo, telefono)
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

  Future<void> completarCita(String citaId) async {
    await _supabase
        .from('citas')
        .update({'estado': 'completada'})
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
  final String? biografia;
  final String? instagramUrl;
  final double rating;

  const PerfilBarbero({
    required this.nombre,
    required this.email,
    required this.telefono,
    this.especialidad,
    this.fotoUrl,
    this.biografia,
    this.instagramUrl,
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
      biografia: b['biografia'],
      instagramUrl: b['instagram_url'],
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
  bool get esCompletada => estado == 'completada';
}

class ReseniaBarbero {
  final String id;
  final int puntuacion;
  final String? comentario;
  final DateTime creadoAt;
  final String nombreCliente;

  const ReseniaBarbero({
    required this.id,
    required this.puntuacion,
    this.comentario,
    required this.creadoAt,
    required this.nombreCliente,
  });

  factory ReseniaBarbero.fromMap(Map<String, dynamic> m) {
    final citaMap = m['citas'] as Map<String, dynamic>? ?? {};
    final clienteMap = citaMap['clientes'] as Map<String, dynamic>? ?? {};
    final usuarioMap = clienteMap['usuarios'] as Map<String, dynamic>? ?? {};
    return ReseniaBarbero(
      id: m['id'].toString(),
      puntuacion: m['puntuacion'] ?? 0,
      comentario: m['comentario'],
      creadoAt: DateTime.parse(m['creado_at']).toLocal(),
      nombreCliente: usuarioMap['nombre_completo'] ?? 'Cliente',
    );
  }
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
