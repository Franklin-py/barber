import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:barber_shop/logic/admin_logic.dart';

class Admin extends StatefulWidget {
  const Admin({super.key});
  static String id = 'Admin';

  @override
  State<Admin> createState() => _AdminState();
}

class _AdminState extends State<Admin> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final screens = [
      const _DashboardScreen(),
      const _ServiciosScreen(),
      const _UsuariosScreen(),
    ];

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.orange,
        elevation: 0,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.orange,
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text(
                'ADMIN',
                style: TextStyle(
                  color: Colors.black,
                  fontWeight: FontWeight.w900,
                  fontSize: 12,
                  letterSpacing: 2,
                ),
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'CJ BARBERSHOP',
              style: TextStyle(
                letterSpacing: 3,
                fontWeight: FontWeight.w900,
                fontSize: 16,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.redAccent),
            tooltip: 'Cerrar sesión',
            onPressed: () async {
              await Supabase.instance.client.auth.signOut();
              if (mounted) Navigator.pushReplacementNamed(context, 'Login');
            },
          ),
        ],
      ),
      body: screens[_selectedIndex],
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.grey[900],
          border: const Border(top: BorderSide(color: Colors.orange, width: 1)),
        ),
        child: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: (i) => setState(() => _selectedIndex = i),
          backgroundColor: Colors.transparent,
          selectedItemColor: Colors.orange,
          unselectedItemColor: Colors.grey,
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold),
          elevation: 0,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.bar_chart_rounded),
              label: 'Dashboard',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.content_cut),
              label: 'Servicios',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.people),
              label: 'Usuarios',
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// DASHBOARD
// ─────────────────────────────────────────────────────────────────────────────

class _DashboardScreen extends StatefulWidget {
  const _DashboardScreen();

  @override
  State<_DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<_DashboardScreen> {
  final _logic = AdminLogic();
  DashboardStats? _stats;
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() => _cargando = true);
    try {
      final stats = await _logic.cargarEstadisticas();
      setState(() {
        _stats = stats;
        _cargando = false;
      });
    } catch (e) {
      setState(() => _cargando = false);
      debugPrint('Error dashboard: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_cargando) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.orange),
      );
    }

    // Si _stats es null después de cargar, hubo un error — mostrar pantalla de reintento
    if (_stats == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Colors.orange, size: 48),
            const SizedBox(height: 16),
            const Text(
              'Error al cargar el dashboard',
              style: TextStyle(color: Colors.white70, fontSize: 16),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
              onPressed: _cargar,
              icon: const Icon(Icons.refresh, color: Colors.black),
              label: const Text(
                'Reintentar',
                style: TextStyle(
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final s = _stats!;

    return RefreshIndicator(
      color: Colors.orange,
      backgroundColor: Colors.grey[900],
      onRefresh: _cargar,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _SeccionTitulo('RESUMEN GENERAL'),
            const SizedBox(height: 16),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.4,
              children: [
                _StatCard(
                  titulo: 'Total Citas',
                  valor: '${s.totalCitas}',
                  icono: Icons.calendar_month,
                  color: Colors.orange,
                ),
                _StatCard(
                  titulo: 'Pendientes',
                  valor: '${s.citasPendientes}',
                  icono: Icons.pending_actions,
                  color: Colors.amber,
                ),
                _StatCard(
                  titulo: 'Clientes',
                  valor: '${s.totalClientes}',
                  icono: Icons.person,
                  color: Colors.blueAccent,
                ),
                _StatCard(
                  titulo: 'Barberos',
                  valor: '${s.totalBarberos}',
                  icono: Icons.content_cut,
                  color: Colors.greenAccent,
                ),
              ],
            ),
            const SizedBox(height: 24),
            const _SeccionTitulo('CITAS RECIENTES'),
            const SizedBox(height: 12),
            if (s.citasRecientes.isEmpty)
              _CajaVacia('No hay citas registradas aún')
            else
              ...s.citasRecientes.map((cita) => _TarjetaCita(cita: cita)),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SERVICIOS
// ─────────────────────────────────────────────────────────────────────────────

class _ServiciosScreen extends StatefulWidget {
  const _ServiciosScreen();

  @override
  State<_ServiciosScreen> createState() => _ServiciosScreenState();
}

class _ServiciosScreenState extends State<_ServiciosScreen> {
  final _logic = AdminLogic();
  List<Map<String, dynamic>> _servicios = [];
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() => _cargando = true);
    try {
      final data = await _logic.cargarServicios();
      setState(() {
        _servicios = data;
        _cargando = false;
      });
    } catch (e) {
      setState(() => _cargando = false);
    }
  }

  void _abrirFormulario({Map<String, dynamic>? servicio}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.grey[900],
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (context) => _FormularioServicio(
        logic: _logic,
        servicio: servicio,
        onGuardado: _cargar,
      ),
    );
  }

  Future<void> _confirmarEliminar(String id, String nombre) async {
    final ok = await _mostrarConfirmacion(
      context,
      titulo: 'Eliminar servicio',
      mensaje: '¿Eliminar "$nombre"? Esta acción no se puede deshacer.',
      accion: 'ELIMINAR',
      colorAccion: Colors.redAccent,
    );
    if (ok != true) return;

    try {
      await _logic.eliminarServicio(id);
      _cargar();
      if (mounted) {
        _mostrarSnack('Servicio eliminado', color: Colors.redAccent);
      }
    } catch (e) {
      if (mounted) _mostrarSnack('Error: $e', color: Colors.red);
    }
  }

  Future<void> _toggleServicio(
    String id,
    String nombre,
    bool activoActual,
  ) async {
    final nuevoEstado = !activoActual;
    final ok = await _mostrarConfirmacion(
      context,
      titulo: nuevoEstado ? 'Activar servicio' : 'Desactivar servicio',
      mensaje: nuevoEstado
          ? '¿Activar "$nombre"? Volverá a aparecer para los clientes.'
          : '¿Desactivar "$nombre"? Quedará oculto para los clientes.',
      accion: nuevoEstado ? 'ACTIVAR' : 'DESACTIVAR',
      colorAccion: nuevoEstado ? Colors.greenAccent : Colors.orange,
    );
    if (ok != true) return;
    try {
      await _logic.toggleServicio(id, nuevoEstado);
      _cargar();
      if (mounted)
        _mostrarSnack(
          nuevoEstado ? 'Servicio activado ✅' : 'Servicio desactivado',
          color: nuevoEstado ? Colors.green : Colors.orange,
        );
    } catch (e) {
      if (mounted) _mostrarSnack('Error: $e', color: Colors.red);
    }
  }

  void _mostrarSnack(String msg, {Color? color}) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(msg), backgroundColor: color));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Colors.orange,
        foregroundColor: Colors.black,
        onPressed: () => _abrirFormulario(),
        icon: const Icon(Icons.add),
        label: const Text(
          'NUEVO',
          style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1),
        ),
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator(color: Colors.orange))
          : RefreshIndicator(
              color: Colors.orange,
              backgroundColor: Colors.grey[900],
              onRefresh: _cargar,
              child: _servicios.isEmpty
                  ? ListView(
                      children: [
                        SizedBox(
                          height: MediaQuery.of(context).size.height * 0.6,
                          child: const Center(
                            child: _CajaVacia(
                              'No hay servicios.\nPresiona + para agregar uno.',
                            ),
                          ),
                        ),
                      ],
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                      itemCount: _servicios.length,
                      itemBuilder: (context, i) {
                        final s = _servicios[i];
                        return _TarjetaServicio(
                          servicio: s,
                          onEditar: () => _abrirFormulario(servicio: s),
                          onEliminar: () => _confirmarEliminar(
                            s['id'].toString(),
                            s['nombre'],
                          ),
                          onToggle: () => _toggleServicio(
                            s['id'].toString(),
                            s['nombre'],
                            s['activo'] == true,
                          ),
                        );
                      },
                    ),
            ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// USUARIOS
// ─────────────────────────────────────────────────────────────────────────────

class _UsuariosScreen extends StatefulWidget {
  const _UsuariosScreen();

  @override
  State<_UsuariosScreen> createState() => _UsuariosScreenState();
}

class _UsuariosScreenState extends State<_UsuariosScreen>
    with SingleTickerProviderStateMixin {
  final _logic = AdminLogic();
  List<UsuarioAdmin> _clientes = [];
  List<UsuarioAdmin> _barberos = [];
  bool _cargando = true;
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _cargar();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _cargar() async {
    setState(() => _cargando = true);
    try {
      final todos = await _logic.cargarUsuarios();
      setState(() {
        _clientes = todos.where((u) => u.rolNombre == 'cliente').toList();
        _barberos = todos.where((u) => u.rolNombre == 'barbero').toList();
        _cargando = false;
      });
    } catch (e) {
      setState(() => _cargando = false);
    }
  }

  Future<void> _onCambiarRol(UsuarioAdmin usuario) async {
    final nombre = usuario.nombre;
    final rolActual = usuario.rolNombre;
    final nuevoRol = _logic.rolOpuesto(rolActual);

    final accion = rolActual == 'cliente'
        ? 'ascender a Barbero'
        : 'cambiar a Cliente';
    final ok = await _mostrarConfirmacion(
      context,
      titulo: rolActual == 'cliente'
          ? '⬆️ Ascender a Barbero'
          : '⬇️ Cambiar a Cliente',
      mensaje: '¿Deseas $accion a "$nombre"?',
      accion: rolActual == 'cliente' ? 'ASCENDER' : 'CAMBIAR',
      colorAccion: rolActual == 'cliente' ? Colors.greenAccent : Colors.orange,
    );
    if (ok != true) return;

    try {
      await _logic.cambiarRol(userId: usuario.id, rolActualNombre: rolActual);
      _cargar();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '$nombre ahora es ${nuevoRol == 'barbero' ? 'Barbero ✂️' : 'Cliente'}',
            ),
            backgroundColor: nuevoRol == 'barbero'
                ? Colors.green
                : Colors.orange,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          color: Colors.black,
          child: TabBar(
            controller: _tabController,
            indicatorColor: Colors.orange,
            indicatorWeight: 3,
            labelColor: Colors.orange,
            unselectedLabelColor: Colors.white38,
            labelStyle: const TextStyle(
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            ),
            tabs: [
              Tab(text: 'CLIENTES (${_clientes.length})'),
              Tab(text: 'BARBEROS (${_barberos.length})'),
            ],
          ),
        ),
        Expanded(
          child: _cargando
              ? const Center(
                  child: CircularProgressIndicator(color: Colors.orange),
                )
              : RefreshIndicator(
                  color: Colors.orange,
                  backgroundColor: Colors.grey[900],
                  onRefresh: _cargar,
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _ListaUsuarios(
                        usuarios: _clientes,
                        rol: 'cliente',
                        onCambiarRol: _onCambiarRol,
                      ),
                      _ListaUsuarios(
                        usuarios: _barberos,
                        rol: 'barbero',
                        onCambiarRol: _onCambiarRol,
                      ),
                    ],
                  ),
                ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// WIDGETS DE UI REUTILIZABLES
// ─────────────────────────────────────────────────────────────────────────────

class _SeccionTitulo extends StatelessWidget {
  final String texto;
  const _SeccionTitulo(this.texto);

  @override
  Widget build(BuildContext context) {
    return Text(
      texto,
      style: const TextStyle(
        color: Colors.orange,
        fontSize: 12,
        fontWeight: FontWeight.bold,
        letterSpacing: 3,
      ),
    );
  }
}

class _CajaVacia extends StatelessWidget {
  final String mensaje;
  const _CajaVacia(this.mensaje);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.inbox, color: Colors.white24, size: 60),
          const SizedBox(height: 16),
          Text(
            mensaje,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white38, fontSize: 15),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String titulo, valor;
  final IconData icono;
  final Color color;

  const _StatCard({
    required this.titulo,
    required this.valor,
    required this.icono,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icono, color: color, size: 28),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                valor,
                style: TextStyle(
                  color: color,
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                titulo,
                style: const TextStyle(color: Colors.white54, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TarjetaCita extends StatelessWidget {
  final Map<String, dynamic> cita;
  const _TarjetaCita({required this.cita});

  @override
  Widget build(BuildContext context) {
    final c = CitaReciente.fromMap(cita);
    final color = c.estado == 'confirmada'
        ? Colors.greenAccent
        : c.estado == 'cancelada'
        ? Colors.red
        : c.estado == 'completada'
        ? Colors.blueAccent
        : Colors.orange;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[800]!),
      ),
      child: Row(
        children: [
          const Icon(Icons.calendar_today, color: Colors.orange, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${c.fechaHora.day}/${c.fechaHora.month}/${c.fechaHora.year}  ${_hora12(c.fechaHora)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${c.nombreCliente} · ${c.nombreServicio}',
                  style: const TextStyle(color: Colors.white54, fontSize: 12),
                ),
                Text(
                  'Barbero: ${c.nombreBarbero}',
                  style: const TextStyle(color: Colors.white38, fontSize: 11),
                ),
              ],
            ),
          ),
          _ChipEstado(estado: c.estado, color: color),
        ],
      ),
    );
  }

  String _hora12(DateTime f) {
    int h = f.hour > 12 ? f.hour - 12 : (f.hour == 0 ? 12 : f.hour);
    return '$h:${f.minute.toString().padLeft(2, '0')} ${f.hour >= 12 ? 'PM' : 'AM'}';
  }
}

class _ChipEstado extends StatelessWidget {
  final String estado;
  final Color color;
  const _ChipEstado({required this.estado, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color),
      ),
      child: Text(
        estado.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class _TarjetaServicio extends StatelessWidget {
  final Map<String, dynamic> servicio;
  final VoidCallback onEditar;
  final VoidCallback onEliminar;
  final VoidCallback onToggle;

  const _TarjetaServicio({
    required this.servicio,
    required this.onEditar,
    required this.onEliminar,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final activo = servicio['activo'] != false;
    return Opacity(
      opacity: activo ? 1.0 : 0.55,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.grey[900],
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: activo ? Colors.grey[800]! : Colors.orange.withOpacity(0.35),
          ),
        ),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 8,
          ),
          leading: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: activo
                  ? Colors.orange.withOpacity(0.15)
                  : Colors.grey.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.content_cut,
              color: activo ? Colors.orange : Colors.grey,
            ),
          ),
          title: Row(
            children: [
              Expanded(
                child: Text(
                  servicio['nombre'] ?? '',
                  style: TextStyle(
                    color: activo ? Colors.white : Colors.white54,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
              if (!activo)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(color: Colors.orange.withOpacity(0.4)),
                  ),
                  child: const Text(
                    'INACTIVO',
                    style: TextStyle(
                      color: Colors.orange,
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                ),
            ],
          ),
          subtitle: servicio['duracion_minutos'] != null
              ? Text(
                  '${servicio['duracion_minutos']} min',
                  style: const TextStyle(color: Colors.white54, fontSize: 13),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                )
              : null,
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '\$${double.parse(servicio['precio'].toString()).toStringAsFixed(2)}',
                style: TextStyle(
                  color: activo ? Colors.orange : Colors.white38,
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                ),
              ),
              PopupMenuButton<String>(
                color: Colors.grey[850],
                icon: const Icon(Icons.more_vert, color: Colors.white54),
                onSelected: (v) {
                  if (v == 'editar') onEditar();
                  if (v == 'toggle') onToggle();
                  if (v == 'eliminar') onEliminar();
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: 'editar',
                    child: Row(
                      children: [
                        Icon(Icons.edit, color: Colors.orange, size: 18),
                        SizedBox(width: 8),
                        Text('Editar', style: TextStyle(color: Colors.white)),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'toggle',
                    child: Row(
                      children: [
                        Icon(
                          activo ? Icons.visibility_off : Icons.visibility,
                          color: activo ? Colors.grey : Colors.greenAccent,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          activo ? 'Desactivar' : 'Activar',
                          style: TextStyle(
                            color: activo ? Colors.grey : Colors.greenAccent,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'eliminar',
                    child: Row(
                      children: [
                        Icon(Icons.delete, color: Colors.redAccent, size: 18),
                        SizedBox(width: 8),
                        Text(
                          'Eliminar',
                          style: TextStyle(color: Colors.redAccent),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ListaUsuarios extends StatelessWidget {
  final List<UsuarioAdmin> usuarios;
  final String rol;
  final Function(UsuarioAdmin) onCambiarRol;

  const _ListaUsuarios({
    required this.usuarios,
    required this.rol,
    required this.onCambiarRol,
  });

  @override
  Widget build(BuildContext context) {
    if (usuarios.isEmpty) {
      return _CajaVacia(
        rol == 'cliente'
            ? 'No hay clientes registrados'
            : 'No hay barberos.\nAsciendo a un cliente desde la pestaña Clientes.',
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: usuarios.length,
      itemBuilder: (context, i) {
        final u = usuarios[i];
        final nombre = u.nombre;
        final esBarbero = u.esBarbero;
        final colorRol = esBarbero ? Colors.greenAccent : Colors.orange;

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            color: Colors.grey[900],
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: esBarbero
                  ? Colors.greenAccent.withOpacity(0.3)
                  : Colors.grey[800]!,
            ),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 8,
            ),
            leading: CircleAvatar(
              backgroundColor: esBarbero
                  ? Colors.greenAccent.withOpacity(0.2)
                  : Colors.grey[800],
              child: Text(
                nombre.isNotEmpty ? nombre[0].toUpperCase() : '?',
                style: TextStyle(
                  color: esBarbero ? Colors.greenAccent : Colors.orange,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ),
            title: Text(
              nombre,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
            subtitle: Text(
              u.email,
              style: const TextStyle(color: Colors.white54, fontSize: 12),
            ),
            trailing: GestureDetector(
              onTap: () => onCambiarRol(u),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: colorRol.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: colorRol),
                ),
                child: Text(
                  esBarbero ? '→ Cliente' : '→ Barbero',
                  style: TextStyle(
                    color: colorRol,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// FORMULARIO DE SERVICIO (Bottom Sheet)
// ─────────────────────────────────────────────────────────────────────────────

class _FormularioServicio extends StatefulWidget {
  final AdminLogic logic;
  final Map<String, dynamic>? servicio;
  final VoidCallback onGuardado;

  const _FormularioServicio({
    required this.logic,
    required this.onGuardado,
    this.servicio,
  });

  @override
  State<_FormularioServicio> createState() => _FormularioServicioState();
}

class _FormularioServicioState extends State<_FormularioServicio> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nombreCtrl;
  late final TextEditingController _precioCtrl;
  late final TextEditingController _duracionCtrl;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    _nombreCtrl = TextEditingController(text: widget.servicio?['nombre'] ?? '');
    _precioCtrl = TextEditingController(
      text: widget.servicio?['precio']?.toString() ?? '',
    );
    _duracionCtrl = TextEditingController(
      text: widget.servicio?['duracion_minutos']?.toString() ?? '30',
    );
  }

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _precioCtrl.dispose();
    _duracionCtrl.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _guardando = true);

    try {
      if (widget.servicio == null) {
        await widget.logic.crearServicio(
          nombre: _nombreCtrl.text.trim(),
          precio: double.parse(_precioCtrl.text),
          duracionMinutos: int.tryParse(_duracionCtrl.text) ?? 30,
        );
      } else {
        await widget.logic.actualizarServicio(
          id: widget.servicio!['id'].toString(),
          nombre: _nombreCtrl.text.trim(),
          precio: double.parse(_precioCtrl.text),
          duracionMinutos: int.tryParse(_duracionCtrl.text) ?? 30,
        );
      }

      if (mounted) {
        Navigator.pop(context);
        widget.onGuardado();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.servicio == null
                  ? 'Servicio creado con éxito'
                  : 'Servicio actualizado',
            ),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      setState(() => _guardando = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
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
            Text(
              widget.servicio == null ? 'NUEVO SERVICIO' : 'EDITAR SERVICIO',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w900,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 24),
            _CampoTexto(
              controller: _nombreCtrl,
              label: 'Nombre del servicio',
              icono: Icons.content_cut,
              validator: (v) =>
                  (v == null || v.isEmpty) ? 'Campo requerido' : null,
            ),
            const SizedBox(height: 16),
            _CampoTexto(
              controller: _precioCtrl,
              label: 'Precio (ej: 15.00)',
              icono: Icons.attach_money,
              teclado: TextInputType.number,
              validator: (v) {
                if (v == null || v.isEmpty) return 'Campo requerido';
                if (double.tryParse(v) == null) return 'Número inválido';
                return null;
              },
            ),
            const SizedBox(height: 16),
            _CampoTexto(
              controller: _duracionCtrl,
              label: 'Duración (minutos)',
              icono: Icons.timer_outlined,
              teclado: TextInputType.number,
              validator: (v) {
                if (v == null || v.isEmpty) return 'Campo requerido';
                if (int.tryParse(v) == null) return 'Número entero requerido';
                return null;
              },
            ),
            const SizedBox(height: 28),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: _guardando ? null : _guardar,
              child: _guardando
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        color: Colors.black,
                        strokeWidth: 2,
                      ),
                    )
                  : Text(
                      widget.servicio == null
                          ? 'CREAR SERVICIO'
                          : 'GUARDAR CAMBIOS',
                      style: const TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.w900,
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
// WIDGET CAMPO DE TEXTO
// ─────────────────────────────────────────────────────────────────────────────

class _CampoTexto extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final IconData icono;
  final TextInputType teclado;
  final String? Function(String?)? validator;
  final int maxLines;

  const _CampoTexto({
    required this.controller,
    required this.label,
    required this.icono,
    this.teclado = TextInputType.text,
    this.validator,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: teclado,
      validator: validator,
      maxLines: maxLines,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        prefixIcon: Icon(icono, color: Colors.grey[600]),
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white54),
        filled: true,
        fillColor: Colors.black,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey[700]!, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.orange, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.redAccent, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.redAccent, width: 2),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// HELPER: DIÁLOGO DE CONFIRMACIÓN REUTILIZABLE
// ─────────────────────────────────────────────────────────────────────────────

Future<bool?> _mostrarConfirmacion(
  BuildContext context, {
  required String titulo,
  required String mensaje,
  required String accion,
  required Color colorAccion,
}) {
  return showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: Colors.grey[900],
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(
        titulo,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
        ),
      ),
      content: Text(mensaje, style: const TextStyle(color: Colors.white70)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text(
            'CANCELAR',
            style: TextStyle(color: Colors.white54),
          ),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: colorAccion),
          onPressed: () => Navigator.pop(context, true),
          child: Text(
            accion,
            style: const TextStyle(
              color: Colors.black,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    ),
  );
}
