import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:barber_shop/logic/cliente_logic.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Servicios fijos del carrusel (las imágenes ya existen en assets/)
// El id corresponde al nombre del servicio en Supabase para hacer el match
// ─────────────────────────────────────────────────────────────────────────────
const _kCortes = [
  {'nombre': 'Buzz Cut', 'imagen': 'assets/buzz.jpeg'},
  {'nombre': 'Low Fade', 'imagen': 'assets/low_fade.jpeg'},
  {'nombre': 'Barba Italiana', 'imagen': 'assets/barba.jpeg'},
  {'nombre': 'Pompadour', 'imagen': 'assets/pompa.jpeg'},
  {'nombre': 'Mullet', 'imagen': 'assets/mullet.jpeg'},
  {'nombre': 'Mid Fade', 'imagen': 'assets/mid_fade.jpeg'},
];

class Cliente extends StatefulWidget {
  const Cliente({super.key});

  @override
  State<Cliente> createState() => _ClienteState();
}

class _ClienteState extends State<Cliente> {
  final _logic = ClienteLogic();

  final PageController _pageController = PageController(viewportFraction: 0.82);
  double _currentPage = 0.0;

  // Datos cargados desde Supabase
  List<Servicio> _servicios = [];
  bool _cargandoServicios = true;

  @override
  void initState() {
    super.initState();
    _pageController.addListener(() {
      if (mounted) setState(() => _currentPage = _pageController.page!);
    });
    _cargarServicios();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _cargarServicios() async {
    setState(() => _cargandoServicios = true);
    try {
      final servicios = await _logic.cargarServicios();
      setState(() {
        _servicios = servicios;
        _cargandoServicios = false;
      });
    } catch (e) {
      setState(() => _cargandoServicios = false);
    }
  }

  // Busca el servicio de Supabase que coincide con el nombre del carrusel
  Servicio? _matchServicio(String nombreCarrusel) {
    final buscar = nombreCarrusel.toLowerCase().trim();
    try {
      return _servicios.firstWhere((s) {
        final sNombre = s.nombre.toLowerCase().trim();
        if (sNombre == buscar) return true;
        final minLen = sNombre.length < buscar.length
            ? sNombre.length
            : buscar.length;
        if (minLen >= 5 &&
            (sNombre.startsWith(buscar) || buscar.startsWith(sNombre))) {
          return true;
        }
        return false;
      });
    } catch (_) {
      return null;
    }
  }

  void _abrirReserva(Servicio servicio) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.grey[900],
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _ModalReserva(logic: _logic, servicio: servicio),
    );
  }

  void _abrirHistorial() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.grey[900],
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _ModalHistorial(logic: _logic),
    );
  }

  void _abrirEditarPerfil() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ModalEditarPerfilCliente(
        logic: _logic,
        onGuardado: () => setState(() {}),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Nombres del carrusel normalizados para comparación exacta
    final nombresCarrusel = _kCortes
        .map((c) => c['nombre']!.toLowerCase().trim())
        .toList();

    // Un servicio va a MÁS SERVICIOS si su nombre NO coincide
    // exactamente (normalizado) con ninguno del carrusel.
    // Usamos startsWith en ambas direcciones para cubrir variantes
    // como "Buzz Cut" ↔ "buzz cut extra" pero NO "Barba" ↔ "Barba Italiana"
    final serviciosExtra = _servicios.where((s) {
      final sNombre = s.nombre.toLowerCase().trim();
      return !nombresCarrusel.any((n) {
        // Coinciden si son iguales, o si uno empieza con el otro
        // (solo si la longitud del más corto >= 5 para no ser muy permisivo)
        if (n == sNombre) return true;
        final minLen = n.length < sNombre.length ? n.length : sNombre.length;
        if (minLen >= 5 && (n.startsWith(sNombre) || sNombre.startsWith(n))) {
          return true;
        }
        return false;
      });
    }).toList();

    return Scaffold(
      backgroundColor: Colors.black,
      drawer: _Drawer(
        logic: _logic,
        onHistorial: _abrirHistorial,
        onEditarPerfil: _abrirEditarPerfil,
      ),
      appBar: AppBar(
        title: const Text(
          'CJ BARBERSHOP',
          style: TextStyle(letterSpacing: 3, fontWeight: FontWeight.w900),
        ),
        backgroundColor: Colors.black,
        foregroundColor: Colors.orange,
        elevation: 0,
        centerTitle: true,
      ),
      body: _cargandoServicios
          ? const Center(child: CircularProgressIndicator(color: Colors.orange))
          : RefreshIndicator(
              color: Colors.orange,
              backgroundColor: Colors.grey[900],
              onRefresh: _cargarServicios,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Título sección carrusel ──
                    const Padding(
                      padding: EdgeInsets.fromLTRB(30, 20, 30, 0),
                      child: Text(
                        'ESTILOS DESTACADOS',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w300,
                          letterSpacing: 4,
                        ),
                      ),
                    ),

                    // ── Carrusel ──
                    SizedBox(
                      height: 480,
                      child: _servicios.isEmpty
                          ? const Center(
                              child: Text(
                                'Agrega servicios desde el panel Admin',
                                style: TextStyle(color: Colors.white38),
                                textAlign: TextAlign.center,
                              ),
                            )
                          : PageView.builder(
                              controller: _pageController,
                              itemCount: _kCortes.length,
                              itemBuilder: (context, index) {
                                final corte = _kCortes[index];
                                final servicio = _matchServicio(
                                  corte['nombre']!,
                                );
                                final escala =
                                    (1 - ((_currentPage - index).abs() * 0.12))
                                        .clamp(0.85, 1.0);

                                return _CardCorte(
                                  nombre: corte['nombre']!,
                                  imagen: corte['imagen']!,
                                  servicio: servicio,
                                  escala: escala,
                                  onReservar: servicio != null
                                      ? () => _abrirReserva(servicio)
                                      : null,
                                );
                              },
                            ),
                    ),

                    // ── Más servicios (dinámicos desde Supabase) ──
                    if (serviciosExtra.isNotEmpty) ...[
                      const Padding(
                        padding: EdgeInsets.fromLTRB(30, 10, 30, 15),
                        child: Text(
                          'MÁS SERVICIOS',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 2,
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Column(
                          children: serviciosExtra
                              .map(
                                (s) => _ItemServicioExtra(
                                  servicio: s,
                                  onTap: () => _abrirReserva(s),
                                ),
                              )
                              .toList(),
                        ),
                      ),
                    ],

                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// DRAWER
// ─────────────────────────────────────────────────────────────────────────────

class _Drawer extends StatelessWidget {
  final ClienteLogic logic;
  final VoidCallback onHistorial;
  final VoidCallback onEditarPerfil;

  const _Drawer({
    required this.logic,
    required this.onHistorial,
    required this.onEditarPerfil,
  });

  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;

    return Drawer(
      backgroundColor: Colors.grey[900],
      child: Column(
        children: [
          UserAccountsDrawerHeader(
            decoration: BoxDecoration(color: Colors.orange[800]),
            currentAccountPicture: const CircleAvatar(
              backgroundColor: Colors.white,
              child: Icon(Icons.person, size: 50, color: Colors.black),
            ),
            accountName: FutureBuilder<String>(
              future: logic.obtenerNombreUsuario(),
              builder: (_, snap) => Text(
                snap.data ?? '...',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ),
            accountEmail: Text(user?.email ?? ''),
          ),
          ListTile(
            leading: const Icon(Icons.history, color: Colors.white),
            title: const Text(
              'Historial de Citas',
              style: TextStyle(color: Colors.white, fontSize: 16),
            ),
            onTap: () {
              Navigator.pop(context);
              onHistorial();
            },
          ),
          ListTile(
            leading: const Icon(Icons.person_outline, color: Colors.orange),
            title: const Text(
              'Editar Perfil',
              style: TextStyle(color: Colors.white, fontSize: 16),
            ),
            onTap: () {
              Navigator.pop(context);
              onEditarPerfil();
            },
          ),
          const Spacer(),
          const Divider(color: Colors.white24),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.redAccent),
            title: const Text(
              'Cerrar Sesión',
              style: TextStyle(
                color: Colors.redAccent,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            onTap: () async {
              await Supabase.instance.client.auth.signOut();
              if (context.mounted) {
                Navigator.pushReplacementNamed(context, 'Login');
              }
            },
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// CARD DEL CARRUSEL
// ─────────────────────────────────────────────────────────────────────────────

class _CardCorte extends StatelessWidget {
  final String nombre;
  final String imagen;
  final Servicio? servicio;
  final double escala;
  final VoidCallback? onReservar;

  const _CardCorte({
    required this.nombre,
    required this.imagen,
    required this.escala,
    this.servicio,
    this.onReservar,
  });

  @override
  Widget build(BuildContext context) {
    return Transform.scale(
      scale: escala,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(35),
          boxShadow: [
            BoxShadow(
              color: Colors.orange.withOpacity(0.05),
              blurRadius: 20,
              spreadRadius: 5,
            ),
          ],
        ),
        child: Stack(
          children: [
            // Imagen
            ClipRRect(
              borderRadius: BorderRadius.circular(35),
              child: Image.asset(
                imagen,
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity,
                alignment: Alignment.topCenter,
                errorBuilder: (_, __, ___) => Container(
                  color: Colors.grey[850],
                  child: const Icon(
                    Icons.content_cut,
                    color: Colors.orange,
                    size: 50,
                  ),
                ),
              ),
            ),
            // Gradiente
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(35),
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.center,
                  colors: [Colors.black.withOpacity(0.95), Colors.transparent],
                ),
              ),
            ),
            // Info + botón
            Positioned(
              bottom: 30,
              left: 20,
              right: 20,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nombre.toUpperCase(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Precio desde Supabase o placeholder
                      servicio != null
                          ? Text(
                              '\$${servicio!.precio.toStringAsFixed(2)}',
                              style: const TextStyle(
                                color: Colors.orange,
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                              ),
                            )
                          : const Text(
                              'No disponible',
                              style: TextStyle(
                                color: Colors.white38,
                                fontSize: 14,
                              ),
                            ),
                      ElevatedButton(
                        onPressed: onReservar,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: onReservar != null
                              ? Colors.orange
                              : Colors.grey[700],
                          foregroundColor: Colors.black,
                          shape: const StadiumBorder(),
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                        ),
                        child: Text(
                          onReservar != null ? 'RESERVAR' : 'NO DISPONIBLE',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// ITEM DE SERVICIO EXTRA (lista de abajo)
// ─────────────────────────────────────────────────────────────────────────────

class _ItemServicioExtra extends StatelessWidget {
  final Servicio servicio;
  final VoidCallback onTap;

  const _ItemServicioExtra({required this.servicio, required this.onTap});

  // Asigna un ícono según palabras clave en el nombre
  IconData get _icono {
    final n = servicio.nombre.toLowerCase();
    if (n.contains('barba') || n.contains('beard'))
      return Icons.face_retouching_natural;
    if (n.contains('lav') || n.contains('wash')) return Icons.waves;
    if (n.contains('facial') || n.contains('limpi')) return Icons.clean_hands;
    if (n.contains('ceja') || n.contains('eyebrow'))
      return Icons.remove_red_eye_outlined;
    if (n.contains('color') || n.contains('tint'))
      return Icons.palette_outlined;
    if (n.contains('keratina') || n.contains('tratam'))
      return Icons.spa_outlined;
    return Icons.content_cut;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: BorderRadius.circular(15),
      ),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: Colors.black,
          child: Icon(_icono, color: Colors.orange, size: 20),
        ),
        title: Text(
          servicio.nombre,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: servicio.duracionMinutos > 0
            ? Text(
                '${servicio.duracionMinutos} min',
                style: const TextStyle(color: Colors.white38, fontSize: 12),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              )
            : null,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '\$${servicio.precio.toStringAsFixed(2)}',
              style: const TextStyle(
                color: Colors.orange,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(width: 6),
            const Icon(Icons.chevron_right, color: Colors.grey),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// MODAL DE RESERVA
// ─────────────────────────────────────────────────────────────────────────────

class _ModalReserva extends StatefulWidget {
  final ClienteLogic logic;
  final Servicio servicio;

  const _ModalReserva({required this.logic, required this.servicio});

  @override
  State<_ModalReserva> createState() => _ModalReservaState();
}

class _ModalReservaState extends State<_ModalReserva> {
  List<Barbero> _todosBarberos = [];
  List<Barbero> _barberosDisponibles = [];
  bool _cargandoBarberos = true;

  DateTime? _fechaElegida;
  TimeOfDay? _horaElegida;
  Barbero? _barberoElegido;
  bool _guardando = false;
  bool _verificandoDisponibilidad = false;

  // Servicios adicionales que se pueden sumar al corte principal
  List<Servicio> _serviciosAdicionales = []; // todos los candidatos
  final List<Servicio> _seleccionados = []; // los que el cliente eligió

  double get _precioTotal =>
      widget.servicio.precio + _seleccionados.fold(0.0, (s, a) => s + a.precio);

  @override
  void initState() {
    super.initState();
    _cargarBarberos();
    _cargarAdicionales();
  }

  Future<void> _cargarBarberos() async {
    setState(() => _cargandoBarberos = true);
    try {
      final barberos = await widget.logic.cargarBarberos();
      setState(() {
        _todosBarberos = barberos;
        _barberosDisponibles = barberos; // al inicio todos disponibles
        _cargandoBarberos = false;
      });
    } catch (e) {
      setState(() => _cargandoBarberos = false);
    }
  }

  Future<void> _cargarAdicionales() async {
    try {
      final todos = await widget.logic.cargarServicios();
      // Adicionales = servicios activos que NO son el servicio principal
      setState(() {
        _serviciosAdicionales = todos
            .where((s) => s.id != widget.servicio.id)
            .toList();
      });
    } catch (_) {}
  }

  // Cuando cambia fecha u hora, re-filtra los barberos disponibles
  Future<void> _actualizarDisponibilidad() async {
    if (_fechaElegida == null || _horaElegida == null) return;

    final fechaHora = DateTime(
      _fechaElegida!.year,
      _fechaElegida!.month,
      _fechaElegida!.day,
      _horaElegida!.hour,
      _horaElegida!.minute,
    );

    setState(() {
      _verificandoDisponibilidad = true;
      _barberoElegido = null; // resetear selección al cambiar horario
    });

    try {
      final disponibles = await widget.logic.cargarBarberosDisponibles(
        fechaHora: fechaHora,
        todosBarberos: _todosBarberos,
      );
      setState(() {
        _barberosDisponibles = disponibles;
        _verificandoDisponibilidad = false;
      });
    } catch (_) {
      setState(() => _verificandoDisponibilidad = false);
    }
  }

  Future<void> _elegirFecha() async {
    final hoy = DateTime.now();
    final fecha = await showDatePicker(
      context: context,
      initialDate: hoy.weekday == 7 ? hoy.add(const Duration(days: 1)) : hoy,
      firstDate: hoy,
      lastDate: hoy.add(const Duration(days: 30)),
      selectableDayPredicate: (d) => d.weekday != 7, // Sin domingos
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.dark(
            primary: Colors.orange,
            surface: Color(0xFF1A1A1A),
          ),
        ),
        child: child!,
      ),
    );
    if (fecha != null) {
      setState(() => _fechaElegida = fecha);
      await _actualizarDisponibilidad();
    }
  }

  Future<void> _elegirHora() async {
    final hora = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 9, minute: 0),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.dark(
            primary: Colors.orange,
            surface: Color(0xFF1A1A1A),
          ),
        ),
        child: child!,
      ),
    );
    if (hora == null) return;

    if (hora.hour < 9 || hora.hour >= 19) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('El horario de atención es de 9:00 AM a 7:00 PM'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }
    setState(() => _horaElegida = hora);
    await _actualizarDisponibilidad();
  }

  Future<void> _confirmarReserva() async {
    if (_barberoElegido == null ||
        _fechaElegida == null ||
        _horaElegida == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Completa todos los campos antes de reservar'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _guardando = true);

    final fechaHora = DateTime(
      _fechaElegida!.year,
      _fechaElegida!.month,
      _fechaElegida!.day,
      _horaElegida!.hour,
      _horaElegida!.minute,
    );

    final error = await widget.logic.agendarCita(
      servicioId: widget.servicio.id,
      barberoId: _barberoElegido!.id,
      fechaHora: fechaHora,
      serviciosAdicionales: _seleccionados,
    );

    if (!mounted) return;
    setState(() => _guardando = false);

    if (error == null) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('¡Cita reservada con éxito! 🎉'),
          backgroundColor: Colors.green,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Barra
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: Colors.grey[700],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            // Encabezado
            Text(
              widget.servicio.nombre.toUpperCase(),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w900,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 4),
            // Precio: base + adicionales seleccionados
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '\$${_precioTotal.toStringAsFixed(2)}',
                  style: const TextStyle(
                    color: Colors.orange,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (_seleccionados.isNotEmpty) ...[
                  const SizedBox(width: 6),
                  Text(
                    '(base \$${widget.servicio.precio.toStringAsFixed(2)})',
                    style: const TextStyle(color: Colors.white38, fontSize: 12),
                  ),
                ],
              ],
            ),
            if (widget.servicio.duracionMinutos > 0) ...[
              const SizedBox(height: 6),
              Text(
                '⏱ ${widget.servicio.duracionMinutos} minutos',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white38, fontSize: 13),
              ),
            ],

            const SizedBox(height: 24),

            // ── Fecha ──
            _BotonSelector(
              icono: Icons.calendar_today,
              texto: _fechaElegida == null
                  ? 'Seleccionar Fecha (Lun – Sáb)'
                  : '${_fechaElegida!.day}/${_fechaElegida!.month}/${_fechaElegida!.year}',
              seleccionado: _fechaElegida != null,
              onTap: _elegirFecha,
            ),
            const SizedBox(height: 12),

            // ── Hora ──
            _BotonSelector(
              icono: Icons.access_time,
              texto: _horaElegida == null
                  ? 'Seleccionar Hora (9 AM – 7 PM)'
                  : _horaElegida!.format(context),
              seleccionado: _horaElegida != null,
              onTap: _elegirHora,
            ),

            const SizedBox(height: 20),

            // ── Selector de barbero ──
            Row(
              children: [
                const Text(
                  'Elige tu barbero:',
                  style: TextStyle(color: Colors.white70, fontSize: 14),
                ),
                const SizedBox(width: 8),
                if (_verificandoDisponibilidad)
                  const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      color: Colors.orange,
                      strokeWidth: 2,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),

            if (_cargandoBarberos)
              const Center(
                child: CircularProgressIndicator(color: Colors.orange),
              )
            else if (_fechaElegida != null &&
                _horaElegida != null &&
                _barberosDisponibles.isEmpty)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.red.withOpacity(0.4)),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.warning_amber,
                      color: Colors.redAccent,
                      size: 20,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'No hay barberos disponibles a esa hora.\nElige otro horario.',
                        style: TextStyle(color: Colors.redAccent, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              )
            else
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children:
                    (_fechaElegida != null && _horaElegida != null
                            ? _barberosDisponibles
                            : _todosBarberos)
                        .map((b) {
                          final seleccionado = _barberoElegido?.id == b.id;
                          return ChoiceChip(
                            label: Text(b.nombre.split(' ').first),
                            selected: seleccionado,
                            onSelected: (_) =>
                                setState(() => _barberoElegido = b),
                            selectedColor: Colors.orange,
                            backgroundColor: Colors.black,
                            side: BorderSide(
                              color: seleccionado
                                  ? Colors.orange
                                  : Colors.grey[700]!,
                            ),
                            labelStyle: TextStyle(
                              color: seleccionado ? Colors.black : Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          );
                        })
                        .toList(),
              ),

            const SizedBox(height: 24),

            // ── Servicios adicionales ──
            if (_serviciosAdicionales.isNotEmpty) ...[
              Row(
                children: [
                  const Icon(
                    Icons.add_circle_outline,
                    color: Colors.orange,
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  const Text(
                    'Agregar servicios extra',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _serviciosAdicionales.map((s) {
                  final sel = _seleccionados.any((x) => x.id == s.id);
                  return GestureDetector(
                    onTap: () => setState(() {
                      sel
                          ? _seleccionados.removeWhere((x) => x.id == s.id)
                          : _seleccionados.add(s);
                    }),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: sel
                            ? Colors.orange.withOpacity(0.15)
                            : Colors.white.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: sel
                              ? Colors.orange
                              : Colors.white.withOpacity(0.15),
                          width: sel ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            sel ? Icons.check_circle : Icons.add_circle_outline,
                            color: sel ? Colors.orange : Colors.white38,
                            size: 15,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            s.nombre,
                            style: TextStyle(
                              color: sel ? Colors.orange : Colors.white70,
                              fontSize: 13,
                              fontWeight: sel
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '+\$${s.precio.toStringAsFixed(2)}',
                            style: TextStyle(
                              color: sel
                                  ? Colors.orange.withOpacity(0.8)
                                  : Colors.white38,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 4),
            ],

            const SizedBox(height: 20),

            // ── Botón confirmar ──
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: _guardando ? null : _confirmarReserva,
              child: _guardando
                  ? const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(
                        color: Colors.black,
                        strokeWidth: 2.5,
                      ),
                    )
                  : const Text(
                      'CONFIRMAR RESERVA',
                      style: TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                        letterSpacing: 1,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// MODAL HISTORIAL
// ─────────────────────────────────────────────────────────────────────────────

class _ModalHistorial extends StatelessWidget {
  final ClienteLogic logic;
  const _ModalHistorial({required this.logic});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.65,
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          // Barra
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: Colors.grey[700],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const Text(
            'MI HISTORIAL',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w900,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: FutureBuilder<List<CitaHistorial>>(
              future: logic.obtenerHistorial(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: Colors.orange),
                  );
                }
                if (!snap.hasData || snap.data!.isEmpty) {
                  return const Center(
                    child: Text(
                      'Aún no tienes citas registradas.',
                      style: TextStyle(color: Colors.white54, fontSize: 16),
                    ),
                  );
                }
                return ListView.builder(
                  itemCount: snap.data!.length,
                  itemBuilder: (_, i) =>
                      _TarjetaHistorial(cita: snap.data![i], logic: logic),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _TarjetaHistorial extends StatelessWidget {
  final CitaHistorial cita;
  final ClienteLogic logic;

  const _TarjetaHistorial({required this.cita, required this.logic});

  @override
  Widget build(BuildContext context) {
    final colorEstado = cita.esConfirmada
        ? Colors.greenAccent
        : cita.esCancelada
        ? Colors.redAccent
        : Colors.orange;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colorEstado.withOpacity(0.3), width: 1.5),
      ),
      child: Row(
        children: [
          const Icon(Icons.calendar_month, color: Colors.orange, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${cita.fechaHora.day}/${cita.fechaHora.month}/${cita.fechaHora.year}  ${ClienteLogic.hora12(cita.fechaHora)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${cita.nombreServicio} · ${cita.nombreBarbero}',
                  style: const TextStyle(color: Colors.white54, fontSize: 12),
                ),
                Text(
                  '\$${cita.precioServicio.toStringAsFixed(2)}',
                  style: const TextStyle(
                    color: Colors.orange,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // Chip de estado
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: colorEstado.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: colorEstado),
                ),
                child: Text(
                  cita.estado.toUpperCase(),
                  style: TextStyle(
                    color: colorEstado,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              // Botón cancelar si aplica
              if (cita.puedeCancel) ...[
                const SizedBox(height: 6),
                GestureDetector(
                  onTap: () async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (_) => AlertDialog(
                        backgroundColor: Colors.grey[900],
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        title: const Text(
                          'Cancelar cita',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        content: const Text(
                          '¿Estás seguro de que quieres cancelar esta cita?',
                          style: TextStyle(color: Colors.white70),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: const Text(
                              'NO',
                              style: TextStyle(color: Colors.white38),
                            ),
                          ),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.redAccent,
                            ),
                            onPressed: () => Navigator.pop(context, true),
                            child: const Text(
                              'SÍ, CANCELAR',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                    if (ok == true) {
                      try {
                        await logic.cancelarCita(cita.id);
                        if (context.mounted) {
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Cita cancelada'),
                              backgroundColor: Colors.redAccent,
                            ),
                          );
                        }
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Error: $e'),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      }
                    }
                  },
                  child: const Text(
                    'Cancelar cita',
                    style: TextStyle(
                      color: Colors.redAccent,
                      fontSize: 11,
                      decoration: TextDecoration.underline,
                      decorationColor: Colors.redAccent,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// WIDGET: BOTÓN SELECTOR (fecha / hora)
// ─────────────────────────────────────────────────────────────────────────────

class _BotonSelector extends StatelessWidget {
  final IconData icono;
  final String texto;
  final bool seleccionado;
  final VoidCallback onTap;

  const _BotonSelector({
    required this.icono,
    required this.texto,
    required this.seleccionado,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      icon: Icon(icono, color: seleccionado ? Colors.black : Colors.grey[600]),
      label: Text(
        texto,
        style: TextStyle(
          color: seleccionado ? Colors.black : Colors.white70,
          fontWeight: seleccionado ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: seleccionado ? Colors.orange : Colors.grey[850],
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        alignment: Alignment.centerLeft,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: seleccionado ? Colors.orange : Colors.grey[700]!,
          ),
        ),
      ),
      onPressed: onTap,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// MODAL EDITAR PERFIL CLIENTE
// ─────────────────────────────────────────────────────────────────────────────

class _ModalEditarPerfilCliente extends StatefulWidget {
  final ClienteLogic logic;
  final VoidCallback onGuardado;

  const _ModalEditarPerfilCliente({
    required this.logic,
    required this.onGuardado,
  });

  @override
  State<_ModalEditarPerfilCliente> createState() =>
      _ModalEditarPerfilClienteState();
}

class _ModalEditarPerfilClienteState extends State<_ModalEditarPerfilCliente> {
  final _telCtrl = TextEditingController();
  final _preferenciasCtrl = TextEditingController();
  final _estiloCtrl = TextEditingController();
  DateTime? _fechaNacimiento;
  bool _cargando = true;
  bool _guardando = false;

  // Estilos predefinidos para chips de selección rápida
  static const _estilos = [
    'Fade clásico',
    'Low Fade',
    'Mid Fade',
    'High Fade',
    'Buzz Cut',
    'Undercut',
    'Pompadour',
    'Mullet',
    'Barba italiana',
    'Barba degradada',
  ];

  @override
  void initState() {
    super.initState();
    _cargarPerfil();
  }

  Future<void> _cargarPerfil() async {
    final perfil = await widget.logic.cargarPerfilCliente();
    if (!mounted) return;
    setState(() {
      _telCtrl.text = perfil?.telefono ?? '';
      _preferenciasCtrl.text = perfil?.preferencias ?? '';
      _estiloCtrl.text = perfil?.estiloFavorito ?? '';
      _fechaNacimiento = perfil?.fechaNacimiento;
      _cargando = false;
    });
  }

  Future<void> _elegirFecha() async {
    final hoy = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _fechaNacimiento ?? DateTime(hoy.year - 20),
      firstDate: DateTime(1950),
      lastDate: DateTime(hoy.year - 10),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.dark(
            primary: Colors.orange,
            onPrimary: Colors.black,
            surface: Color(0xFF1A1A1A),
            onSurface: Colors.white,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _fechaNacimiento = picked);
  }

  Future<void> _guardar() async {
    setState(() => _guardando = true);

    String? fechaStr;
    if (_fechaNacimiento != null) {
      final f = _fechaNacimiento!;
      fechaStr =
          '${f.year}-${f.month.toString().padLeft(2, '0')}-${f.day.toString().padLeft(2, '0')}';
    }

    final error = await widget.logic.actualizarPerfilCliente(
      telefono: _telCtrl.text.trim().isEmpty ? null : _telCtrl.text.trim(),
      preferencias: _preferenciasCtrl.text.trim().isEmpty
          ? null
          : _preferenciasCtrl.text.trim(),
      estiloFavorito: _estiloCtrl.text.trim().isEmpty
          ? null
          : _estiloCtrl.text.trim(),
      fechaNacimiento: fechaStr,
    );

    if (!mounted) return;
    setState(() => _guardando = false);

    if (error == null) {
      Navigator.pop(context);
      widget.onGuardado();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Perfil actualizado ✅'),
          backgroundColor: Colors.green,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error), backgroundColor: Colors.red),
      );
    }
  }

  @override
  void dispose() {
    _telCtrl.dispose();
    _preferenciasCtrl.dispose();
    _estiloCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF1A1A1A),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(24, 20, 24, 24 + bottom),
      child: _cargando
          ? const SizedBox(
              height: 200,
              child: Center(
                child: CircularProgressIndicator(color: Colors.orange),
              ),
            )
          : SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Handle
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Título
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.orange.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.person_outline,
                          color: Colors.orange,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        'Mi Perfil',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Teléfono
                  _CampoCliente(
                    ctrl: _telCtrl,
                    label: 'Teléfono',
                    icono: Icons.phone_outlined,
                    hint: '+58 412...',
                    tipo: TextInputType.phone,
                  ),
                  const SizedBox(height: 14),

                  // Fecha de nacimiento
                  GestureDetector(
                    onTap: _elegirFecha,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.cake_outlined,
                            color: Colors.orange,
                            size: 18,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Fecha de nacimiento',
                                  style: TextStyle(
                                    color: Colors.orange,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _fechaNacimiento != null
                                      ? '${_fechaNacimiento!.day}/${_fechaNacimiento!.month}/${_fechaNacimiento!.year}'
                                      : 'Toca para seleccionar',
                                  style: TextStyle(
                                    color: _fechaNacimiento != null
                                        ? Colors.white
                                        : Colors.white30,
                                    fontSize: 15,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right,
                            color: Colors.white38,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Preferencias
                  _CampoCliente(
                    ctrl: _preferenciasCtrl,
                    label: 'Preferencias (horario, atención, etc.)',
                    icono: Icons.tune_outlined,
                    hint: 'Ej: Prefiero citas en la mañana...',
                    maxLines: 2,
                  ),
                  const SizedBox(height: 14),

                  // Estilo favorito
                  const Text(
                    'Estilo favorito',
                    style: TextStyle(
                      color: Colors.orange,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Chips de selección rápida
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _estilos.map((e) {
                      final sel = _estiloCtrl.text == e;
                      return GestureDetector(
                        onTap: () =>
                            setState(() => _estiloCtrl.text = sel ? '' : e),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: sel
                                ? Colors.orange
                                : Colors.white.withOpacity(0.07),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: sel
                                  ? Colors.orange
                                  : Colors.white.withOpacity(0.12),
                            ),
                          ),
                          child: Text(
                            e,
                            style: TextStyle(
                              color: sel ? Colors.black : Colors.white70,
                              fontSize: 13,
                              fontWeight: sel
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 8),
                  // Campo libre si quiere escribir otro
                  _CampoCliente(
                    ctrl: _estiloCtrl,
                    label: 'O escribe tu estilo',
                    icono: Icons.content_cut,
                    hint: 'Ej: Barba italiana larga...',
                  ),
                  const SizedBox(height: 28),

                  // Botón guardar
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: _guardando ? null : _guardar,
                      child: _guardando
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                color: Colors.black,
                                strokeWidth: 2.5,
                              ),
                            )
                          : const Text(
                              'GUARDAR',
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 15,
                                letterSpacing: 1,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _CampoCliente extends StatelessWidget {
  final TextEditingController ctrl;
  final String label;
  final IconData icono;
  final String? hint;
  final int maxLines;
  final TextInputType tipo;

  const _CampoCliente({
    required this.ctrl,
    required this.label,
    required this.icono,
    this.hint,
    this.maxLines = 1,
    this.tipo = TextInputType.text,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: ctrl,
      maxLines: maxLines,
      keyboardType: tipo,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.white30, fontSize: 13),
        labelStyle: const TextStyle(color: Colors.orange, fontSize: 13),
        prefixIcon: Icon(icono, color: Colors.orange, size: 18),
        filled: true,
        fillColor: Colors.white.withOpacity(0.05),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.white12),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.orange, width: 1.5),
        ),
      ),
    );
  }
}
