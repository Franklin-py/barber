// ─────────────────────────────────────────────────────────────────────────────
// MODELO PERFIL CLIENTE
// ─────────────────────────────────────────────────────────────────────────────
import 'package:supabase_flutter/supabase_flutter.dart';

class PerfilCliente {
  final String nombre;
  final String email;
  final String? telefono;
  final DateTime? fechaNacimiento;
  final String? preferencias;
  final String? estiloFavorito;

  const PerfilCliente({
    required this.nombre,
    required this.email,
    this.telefono,
    this.fechaNacimiento,
    this.preferencias,
    this.estiloFavorito,
  });

  factory PerfilCliente.fromMap(Map<String, dynamic> m) {
    final c = m['clientes'] as Map<String, dynamic>? ?? {};
    DateTime? nacimiento;
    if (c['fecha_nacimiento'] != null) {
      try {
        nacimiento = DateTime.parse(c['fecha_nacimiento']);
      } catch (_) {}
    }
    return PerfilCliente(
      nombre: m['nombre_completo'] ?? '',
      email: m['email'] ?? '',
      telefono: m['telefono'],
      fechaNacimiento: nacimiento,
      preferencias: c['preferencias'],
      estiloFavorito: c['estilo_favorito'],
    );
  }

  String get iniciales {
    final p = nombre.trim().split(' ');
    return p.map((x) => x.isNotEmpty ? x[0] : '').take(2).join().toUpperCase();
  }

  int? get edad {
    if (fechaNacimiento == null) return null;
    final hoy = DateTime.now();
    int e = hoy.year - fechaNacimiento!.year;
    if (hoy.month < fechaNacimiento!.month ||
        (hoy.month == fechaNacimiento!.month &&
            hoy.day < fechaNacimiento!.day)) {
      e--;
    }
    return e;
  }
}

/// Lógica del Cliente adaptada al esquema real:
/// - citas.cliente_id → clientes.id (NO usuarios.id)
/// - citas.barbero_id → barberos.id (NO usuarios.id)
/// - Para listar barberos: barberos JOIN usuarios
class ClienteLogic {
  final _supabase = Supabase.instance.client;

  String get _usuarioId => _supabase.auth.currentUser!.id;

  // ── PERFIL ────────────────────────────────────────────────────────────────

  Future<String> obtenerNombreUsuario() async {
    try {
      final data = await _supabase
          .from('usuarios')
          .select('nombre_completo')
          .eq('id', _usuarioId)
          .maybeSingle();
      return data?['nombre_completo']?.toString() ??
          _supabase.auth.currentUser?.email?.split('@')[0] ??
          'Usuario';
    } catch (_) {
      return 'Usuario';
    }
  }

  /// Obtiene el clientes.id del usuario autenticado.
  /// Se necesita para insertar y consultar citas.
  Future<String?> _obtenerClienteId() async {
    var data = await _supabase
        .from('clientes')
        .select('id')
        .eq('usuario_id', _usuarioId)
        .maybeSingle();

    // Si no tiene registro en clientes, lo creamos automáticamente
    if (data == null) {
      final inserted = await _supabase
          .from('clientes')
          .insert({'usuario_id': _usuarioId})
          .select('id')
          .maybeSingle();
      data = inserted;
    }

    return data?['id']?.toString();
  }

  // ── PERFIL CLIENTE ───────────────────────────────────────────────────────

  Future<PerfilCliente?> cargarPerfilCliente() async {
    final clienteId = await _obtenerClienteId();
    if (clienteId == null) return null;

    final data = await _supabase
        .from('usuarios')
        .select('''
          nombre_completo, email, telefono,
          clientes!clientes_usuario_id_fkey(
            id, fecha_nacimiento, preferencias, estilo_favorito
          )
        ''')
        .eq('id', _usuarioId)
        .maybeSingle();

    if (data == null) return null;
    return PerfilCliente.fromMap(data);
  }

  Future<String?> actualizarPerfilCliente({
    String? fechaNacimiento, // formato 'YYYY-MM-DD'
    String? preferencias,
    String? estiloFavorito,
    String? telefono,
  }) async {
    try {
      final clienteId = await _obtenerClienteId();
      if (clienteId == null) return 'No se encontró tu perfil';

      // Actualizar tabla clientes
      final updateCliente = <String, dynamic>{};
      if (fechaNacimiento != null)
        updateCliente['fecha_nacimiento'] = fechaNacimiento;
      if (preferencias != null) updateCliente['preferencias'] = preferencias;
      if (estiloFavorito != null)
        updateCliente['estilo_favorito'] = estiloFavorito;
      if (updateCliente.isNotEmpty) {
        await _supabase
            .from('clientes')
            .update(updateCliente)
            .eq('id', clienteId);
      }

      // Actualizar tabla usuarios (teléfono)
      if (telefono != null) {
        await _supabase
            .from('usuarios')
            .update({'telefono': telefono})
            .eq('id', _usuarioId);
      }

      return null; // éxito
    } catch (e) {
      return 'Error al actualizar: $e';
    }
  }

  // ── SERVICIOS ─────────────────────────────────────────────────────────────

  Future<List<Servicio>> cargarServicios() async {
    final data = await _supabase
        .from('servicios')
        .select()
        .eq('activo', true)
        .order('nombre', ascending: true);
    return List<Map<String, dynamic>>.from(data).map(Servicio.fromMap).toList();
  }

  // ── BARBEROS ──────────────────────────────────────────────────────────────

  /// Carga todos los que tienen registro en tabla barberos,
  /// sin importar el rol (barbero o admin pueden atender).
  /// Solo excluye usuarios con rol cliente puro (sin registro en barberos).
  Future<List<Barbero>> cargarBarberos() async {
    // Obtener rol cliente para excluirlos
    final rolClienteData = await _supabase
        .from('roles')
        .select('id')
        .eq('nombre', 'cliente')
        .maybeSingle();
    final rolClienteId = rolClienteData?['id']?.toString();

    final data = await _supabase
        .from('barberos')
        .select(
          'id, especialidad, usuarios!barberos_usuario_id_fkey(nombre_completo, rol_id)',
        )
        .order('id', ascending: true);

    return List<Map<String, dynamic>>.from(data)
        .where((b) {
          final u = b['usuarios'] as Map<String, dynamic>? ?? {};
          // Excluir solo si tiene rol cliente explícito
          final esCliente =
              rolClienteId != null && u['rol_id']?.toString() == rolClienteId;
          return !esCliente;
        })
        .map(Barbero.fromMap)
        .toList();
  }

  /// Filtra barberos sin cita en una ventana de ±29 min alrededor de fechaHora.
  Future<List<Barbero>> cargarBarberosDisponibles({
    required DateTime fechaHora,
    required List<Barbero> todosBarberos,
  }) async {
    final desde = fechaHora.toUtc().subtract(const Duration(minutes: 29));
    final hasta = fechaHora.toUtc().add(const Duration(minutes: 29));

    final ocupados = await _supabase
        .from('citas')
        .select('barbero_id')
        .neq('estado', 'cancelada')
        .gte('fecha_hora', desde.toIso8601String())
        .lte('fecha_hora', hasta.toIso8601String());

    final idsOcupados = List<Map<String, dynamic>>.from(
      ocupados,
    ).map((c) => c['barbero_id'].toString()).toSet();

    return todosBarberos.where((b) => !idsOcupados.contains(b.id)).toList();
  }

  // ── VALIDACIONES ──────────────────────────────────────────────────────────

  /// Verifica si el cliente ya tiene una cita activa (pendiente o confirmada).
  Future<bool> tienesCitaActiva() async {
    final clienteId = await _obtenerClienteId();
    if (clienteId == null) return false;

    final data = await _supabase
        .from('citas')
        .select('id')
        .eq('cliente_id', clienteId)
        .or('estado.eq.pendiente,estado.eq.confirmada')
        .limit(1);

    return (data as List).isNotEmpty;
  }

  /// Verifica si un barbero ya tiene cita en ese horario.
  Future<bool> horarioOcupado({
    required String barberoId,
    required DateTime fechaHora,
  }) async {
    final desde = fechaHora.toUtc().subtract(const Duration(minutes: 29));
    final hasta = fechaHora.toUtc().add(const Duration(minutes: 29));

    final data = await _supabase
        .from('citas')
        .select('id')
        .eq('barbero_id', barberoId)
        .neq('estado', 'cancelada')
        .gte('fecha_hora', desde.toIso8601String())
        .lte('fecha_hora', hasta.toIso8601String())
        .limit(1);

    return (data as List).isNotEmpty;
  }

  // ── AGENDAR ───────────────────────────────────────────────────────────────

  /// Agenda una cita con todas las validaciones.
  /// [serviciosAdicionales] son servicios extras (ej: barba, black mask).
  /// Se guardan en el campo notas como referencia ya que citas solo tiene un servicio_id.
  /// Retorna null si fue exitoso, o un mensaje de error.
  Future<String?> agendarCita({
    required String servicioId,
    required String barberoId,
    required DateTime fechaHora,
    List<Servicio> serviciosAdicionales = const [],
  }) async {
    // 1. No agendar en el pasado
    if (fechaHora.isBefore(DateTime.now())) {
      return 'No puedes agendar en una fecha u hora pasada.';
    }

    // 2. Obtener id del cliente
    final clienteId = await _obtenerClienteId();
    if (clienteId == null) {
      return 'No se encontró tu perfil de cliente. Contacta al administrador.';
    }

    // 3. Límite de 1 cita activa
    if (await tienesCitaActiva()) {
      return 'Ya tienes una cita activa. Espera a que sea atendida o cancélala.';
    }

    // 4. Verificar disponibilidad del barbero
    if (await horarioOcupado(barberoId: barberoId, fechaHora: fechaHora)) {
      return 'Ese barbero ya tiene una cita a esa hora. Elige otro horario.';
    }

    // 5. Insertar — cliente_id es el id de la tabla clientes, no de usuarios
    // Los servicios adicionales se guardan en notas para referencia del barbero
    String? notasAdicionales;
    if (serviciosAdicionales.isNotEmpty) {
      final nombres = serviciosAdicionales.map((s) => s.nombre).join(', ');
      notasAdicionales = 'Adicionales: $nombres';
    }

    await _supabase.from('citas').insert({
      'cliente_id': clienteId,
      'barbero_id': barberoId,
      'servicio_id': servicioId,
      'fecha_hora': fechaHora.toUtc().toIso8601String(),
      'estado': 'pendiente',
      if (notasAdicionales != null) 'notas': notasAdicionales,
    });

    return null; // éxito
  }

  // ── HISTORIAL ─────────────────────────────────────────────────────────────

  Future<List<CitaHistorial>> obtenerHistorial() async {
    final clienteId = await _obtenerClienteId();
    if (clienteId == null) return [];

    final data = await _supabase
        .from('citas')
        .select('''
          id, fecha_hora, estado,
          servicios!citas_servicio_id_fkey(nombre, precio),
          barberos!citas_barbero_id_fkey(
            usuarios!barberos_usuario_id_fkey(nombre_completo)
          )
        ''')
        .eq('cliente_id', clienteId)
        .order('fecha_hora', ascending: false);

    return List<Map<String, dynamic>>.from(
      data,
    ).map(CitaHistorial.fromMap).toList();
  }

  Future<void> cancelarCita(String citaId) async {
    final clienteId = await _obtenerClienteId();
    if (clienteId == null) return;

    await _supabase
        .from('citas')
        .update({'estado': 'cancelada'})
        .eq('id', citaId)
        .eq('cliente_id', clienteId);
  }

  // ── HELPERS ───────────────────────────────────────────────────────────────

  static String hora12(DateTime f) {
    int h = f.hour > 12 ? f.hour - 12 : (f.hour == 0 ? 12 : f.hour);
    return '$h:${f.minute.toString().padLeft(2, '0')} ${f.hour >= 12 ? 'PM' : 'AM'}';
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// MODELOS
// ─────────────────────────────────────────────────────────────────────────────

class Servicio {
  final String id;
  final String nombre;
  final double precio;
  final int duracionMinutos;

  const Servicio({
    required this.id,
    required this.nombre,
    required this.precio,
    required this.duracionMinutos,
  });

  factory Servicio.fromMap(Map<String, dynamic> m) => Servicio(
    id: m['id'].toString(),
    nombre: m['nombre'] ?? '',
    precio: double.tryParse(m['precio'].toString()) ?? 0.0,
    duracionMinutos: m['duracion_minutos'] ?? 30,
  );
}

class Barbero {
  final String id; // barberos.id
  final String nombre;
  final String? especialidad;

  const Barbero({required this.id, required this.nombre, this.especialidad});

  factory Barbero.fromMap(Map<String, dynamic> m) {
    final usuario = m['usuarios'] as Map<String, dynamic>? ?? {};
    return Barbero(
      id: m['id'].toString(),
      nombre: usuario['nombre_completo'] ?? 'Barbero',
      especialidad: m['especialidad'],
    );
  }
}

class CitaHistorial {
  final String id;
  final DateTime fechaHora;
  final String estado;
  final String nombreServicio;
  final double precioServicio;
  final String nombreBarbero;

  const CitaHistorial({
    required this.id,
    required this.fechaHora,
    required this.estado,
    required this.nombreServicio,
    required this.precioServicio,
    required this.nombreBarbero,
  });

  factory CitaHistorial.fromMap(Map<String, dynamic> m) {
    final s = m['servicios'] as Map<String, dynamic>? ?? {};
    final b = m['barberos'] as Map<String, dynamic>? ?? {};
    final u = b['usuarios'] as Map<String, dynamic>? ?? {};

    return CitaHistorial(
      id: m['id'].toString(),
      fechaHora: DateTime.parse(m['fecha_hora']).toLocal(),
      estado: m['estado'] ?? 'pendiente',
      nombreServicio: s['nombre'] ?? 'Servicio',
      precioServicio: double.tryParse(s['precio']?.toString() ?? '0') ?? 0.0,
      nombreBarbero: u['nombre_completo'] ?? 'Barbero',
    );
  }

  bool get esPendiente => estado == 'pendiente';
  bool get esConfirmada => estado == 'confirmada';
  bool get esCancelada => estado == 'cancelada';
  bool get puedeCancel => esPendiente || esConfirmada;
}
