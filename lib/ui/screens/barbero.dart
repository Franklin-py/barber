import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:barber_shop/logic/barbero_logic.dart';

class Barbero extends StatefulWidget {
  const Barbero({super.key});
  static String id = 'Barbero';

  @override
  State<Barbero> createState() => _BarberoState();
}

class _BarberoState extends State<Barbero> with SingleTickerProviderStateMixin {
  final _logic = BarberoLogic();
  late TabController _tabController;

  PerfilBarbero? _perfil;
  EstadisticasBarbero? _stats;
  List<CitaBarbero> _citasHoy = [];
  List<CitaBarbero> _citasFuturas = [];
  List<ReseniaBarbero> _resenias = [];
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _cargarTodo();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _cargarTodo() async {
    setState(() => _cargando = true);
    try {
      final results = await Future.wait([
        _logic.cargarPerfil(),
        _logic.cargarEstadisticas(),
        _logic.cargarCitasHoy(),
        _logic.cargarCitasFuturas(),
        _logic.cargarResenias(),
      ]);

      setState(() {
        _perfil = results[0] as PerfilBarbero?;
        _stats = results[1] as EstadisticasBarbero;
        _citasHoy = results[2] as List<CitaBarbero>;
        _citasFuturas = results[3] as List<CitaBarbero>;
        _resenias = results[4] as List<ReseniaBarbero>;
        _cargando = false;
      });
    } catch (e) {
      setState(() => _cargando = false);
      debugPrint('Error cargando datos del barbero: $e');
    }
  }

  // ── Acciones ──────────────────────────────────────────────────────────────

  Future<void> _onConfirmar(CitaBarbero cita) async {
    final ok = await _dialogo(
      titulo: '✅ Confirmar cita',
      mensaje:
          '¿Confirmar la cita de ${cita.nombreCliente} a las ${BarberoLogic.hora12(cita.fechaHora)}?',
      accion: 'CONFIRMAR',
      color: Colors.greenAccent,
    );
    if (ok != true) return;

    try {
      await _logic.confirmarCita(cita.id);
      _cargarTodo();
      _snack('Cita confirmada ✅', color: Colors.green);
    } catch (e) {
      _snack('Error: $e', color: Colors.red);
    }
  }

  Future<void> _onCancelar(CitaBarbero cita) async {
    final ok = await _dialogo(
      titulo: '❌ Cancelar cita',
      mensaje:
          '¿Cancelar la cita de ${cita.nombreCliente}? El cliente será notificado.',
      accion: 'CANCELAR',
      color: Colors.redAccent,
    );
    if (ok != true) return;

    try {
      await _logic.cancelarCita(cita.id);
      _cargarTodo();
      _snack('Cita cancelada', color: Colors.redAccent);
    } catch (e) {
      _snack('Error: $e', color: Colors.red);
    }
  }

  // ── Helpers UI ────────────────────────────────────────────────────────────

  void _snack(String msg, {Color? color}) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(msg), backgroundColor: color));
  }

  Future<bool?> _dialogo({
    required String titulo,
    required String mensaje,
    required String accion,
    required Color color,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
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
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(
              'CANCELAR',
              style: TextStyle(color: Colors.white38),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: color),
            onPressed: () => Navigator.pop(ctx, true),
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

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        title: const Text(
          'CJ BARBERSHOP',
          style: TextStyle(
            color: Colors.orange,
            letterSpacing: 3,
            fontWeight: FontWeight.w900,
            fontSize: 16,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.redAccent),
            onPressed: () async {
              await Supabase.instance.client.auth.signOut();
              if (mounted) Navigator.pushReplacementNamed(context, 'Login');
            },
          ),
        ],
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator(color: Colors.orange))
          : RefreshIndicator(
              color: Colors.orange,
              backgroundColor: Colors.grey[900],
              onRefresh: _cargarTodo,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  // ── Cabecera con perfil + stats ──
                  SliverToBoxAdapter(
                    child: _Cabecera(perfil: _perfil, stats: _stats),
                  ),

                  // ── TabBar ──
                  SliverPersistentHeader(
                    pinned: true,
                    delegate: _TabBarDelegate(
                      TabBar(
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
                          Tab(text: 'HOY (${_citasHoy.length})'),
                          Tab(text: 'PRÓXIMAS (${_citasFuturas.length})'),
                          Tab(text: 'RESEÑAS (${_resenias.length})'),
                        ],
                      ),
                    ),
                  ),

                  // ── Contenido de las tabs ──
                  SliverFillRemaining(
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        _ListaCitas(
                          citas: _citasHoy,
                          mensajeVacio: 'No tienes citas para hoy 🎉',
                          onConfirmar: _onConfirmar,
                          onCancelar: _onCancelar,
                        ),
                        _ListaCitas(
                          citas: _citasFuturas,
                          mensajeVacio: 'No hay citas futuras agendadas',
                          onConfirmar: _onConfirmar,
                          onCancelar: _onCancelar,
                        ),
                        _ListaResenias(resenias: _resenias),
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
// CABECERA: PERFIL + ESTADÍSTICAS
// ─────────────────────────────────────────────────────────────────────────────

// ─────────────────────────────────────────────────────────────────────────────
// CABECERA: PERFIL + ESTADÍSTICAS
// ─────────────────────────────────────────────────────────────────────────────

class _Cabecera extends StatelessWidget {
  final PerfilBarbero? perfil;
  final EstadisticasBarbero? stats;

  const _Cabecera({required this.perfil, required this.stats});

  @override
  Widget build(BuildContext context) {
    final nombre = perfil?.nombre ?? 'Barbero';
    final iniciales = perfil?.iniciales ?? '?';
    final especialidad = perfil?.especialidad;
    final rating = perfil?.rating ?? 0.0;
    final instagramUrl = perfil?.instagramUrl;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [Colors.orange, Color(0xFFFF6B00)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.orange.withOpacity(0.4),
                      blurRadius: 12,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Center(
                  child: Text(
                    iniciales,
                    style: const TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.w900,
                      fontSize: 22,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'BIENVENIDO',
                      style: TextStyle(
                        color: Colors.orange,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      nombre,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Row(
                      children: [
                        Container(
                          margin: const EdgeInsets.only(top: 4),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.greenAccent.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: Colors.greenAccent.withOpacity(0.5),
                            ),
                          ),
                          child: const Text(
                            'BARBERO ✂️',
                            style: TextStyle(
                              color: Colors.greenAccent,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1,
                            ),
                          ),
                        ),
                        if (especialidad != null) ...[
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              especialidad,
                              style: const TextStyle(
                                color: Colors.white54,
                                fontSize: 11,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.star_rounded,
                        color: Colors.amber,
                        size: 18,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        rating.toStringAsFixed(1),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  if (instagramUrl != null && instagramUrl.isNotEmpty)
                    GestureDetector(
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Instagram: $instagramUrl'),
                            action: SnackBarAction(
                              label: 'OK',
                              onPressed: () {},
                            ),
                            backgroundColor: const Color(0xFF833AB4),
                          ),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [
                              Color(0xFFE1306C),
                              Color(0xFF833AB4),
                              Color(0xFFFCAF45),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.camera_alt_rounded,
                              color: Colors.white,
                              size: 13,
                            ),
                            SizedBox(width: 4),
                            Text(
                              'Instagram',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    GestureDetector(
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Edita tu perfil para agregar tu Instagram',
                            ),
                            backgroundColor: Colors.grey,
                          ),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.grey[800],
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.white24),
                        ),
                        child: const Text(
                          '+ Agregar Instagram',
                          style: TextStyle(color: Colors.white54, fontSize: 10),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),
          if (stats != null)
            Row(
              children: [
                Expanded(
                  child: _MiniStat(
                    label: 'Citas hoy',
                    valor: '${stats!.citasHoy}',
                    icono: Icons.calendar_today,
                    color: Colors.orange,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MiniStat(
                    label: 'Pendientes',
                    valor: '${stats!.citasPendientesHoy}',
                    icono: Icons.pending_actions,
                    color: Colors.amber,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MiniStat(
                    label: 'Hoy',
                    valor: '\$${stats!.ingresosHoy.toStringAsFixed(2)}',
                    icono: Icons.attach_money,
                    color: Colors.greenAccent,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MiniStat(
                    label: 'Semana',
                    valor: '\$${stats!.ingresosSemana.toStringAsFixed(2)}',
                    icono: Icons.trending_up,
                    color: Colors.blueAccent,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label, valor;
  final IconData icono;
  final Color color;

  const _MiniStat({
    required this.label,
    required this.valor,
    required this.icono,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Icon(icono, color: color, size: 20),
          const SizedBox(height: 6),
          Text(
            valor,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w900,
              fontSize: 14,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(color: Colors.white38, fontSize: 10),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// LISTA DE CITAS
// ─────────────────────────────────────────────────────────────────────────────

class _ListaCitas extends StatelessWidget {
  final List<CitaBarbero> citas;
  final String mensajeVacio;
  final Future<void> Function(CitaBarbero) onConfirmar;
  final Future<void> Function(CitaBarbero) onCancelar;

  const _ListaCitas({
    required this.citas,
    required this.mensajeVacio,
    required this.onConfirmar,
    required this.onCancelar,
  });

  @override
  Widget build(BuildContext context) {
    if (citas.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.event_available, color: Colors.white24, size: 64),
            const SizedBox(height: 16),
            Text(
              mensajeVacio,
              style: const TextStyle(color: Colors.white38, fontSize: 16),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      itemCount: citas.length,
      itemBuilder: (context, i) => _TarjetaCita(
        cita: citas[i],
        onConfirmar: () => onConfirmar(citas[i]),
        onCancelar: () => onCancelar(citas[i]),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// TARJETA DE CITA
// ─────────────────────────────────────────────────────────────────────────────

class _TarjetaCita extends StatelessWidget {
  final CitaBarbero cita;
  final VoidCallback onConfirmar;
  final VoidCallback onCancelar;

  const _TarjetaCita({
    required this.cita,
    required this.onConfirmar,
    required this.onCancelar,
  });

  @override
  Widget build(BuildContext context) {
    final colorEstado = cita.esConfirmada
        ? Colors.greenAccent
        : cita.esCancelada
        ? Colors.redAccent
        : Colors.orange;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colorEstado.withOpacity(0.25), width: 1.5),
      ),
      child: Column(
        children: [
          // ── Franja superior: hora + estado ──
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: colorEstado.withOpacity(0.08),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(18),
                topRight: Radius.circular(18),
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.access_time, color: colorEstado, size: 18),
                const SizedBox(width: 8),
                Text(
                  BarberoLogic.hora12(cita.fechaHora),
                  style: TextStyle(
                    color: colorEstado,
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '· ${BarberoLogic.fechaCorta(cita.fechaHora)}',
                  style: const TextStyle(color: Colors.white38, fontSize: 13),
                ),
                const Spacer(),
                _ChipEstado(estado: cita.estado, color: colorEstado),
              ],
            ),
          ),

          // ── Cuerpo: cliente + servicio ──
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: Colors.black,
                      child: Text(
                        cita.nombreCliente.isNotEmpty
                            ? cita.nombreCliente[0].toUpperCase()
                            : '?',
                        style: const TextStyle(
                          color: Colors.orange,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            cita.nombreCliente,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          if (cita.telefonoCliente.isNotEmpty)
                            Row(
                              children: [
                                const Icon(
                                  Icons.phone,
                                  color: Colors.white38,
                                  size: 13,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  cita.telefonoCliente,
                                  style: const TextStyle(
                                    color: Colors.white38,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          cita.nombreServicio,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          '\$${cita.precioServicio.toStringAsFixed(2)}',
                          style: const TextStyle(
                            color: Colors.orange,
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                // ── Botones de acción (solo si está pendiente) ──
                if (cita.esPendiente) ...[
                  const SizedBox(height: 14),
                  const Divider(color: Colors.white12, height: 1),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: onCancelar,
                          icon: const Icon(
                            Icons.close,
                            size: 16,
                            color: Colors.redAccent,
                          ),
                          label: const Text(
                            'CANCELAR',
                            style: TextStyle(
                              color: Colors.redAccent,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(
                              color: Colors.redAccent.withOpacity(0.5),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: onConfirmar,
                          icon: const Icon(
                            Icons.check,
                            size: 16,
                            color: Colors.black,
                          ),
                          label: const Text(
                            'CONFIRMAR',
                            style: TextStyle(
                              color: Colors.black,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.greenAccent,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// CHIP DE ESTADO
// ─────────────────────────────────────────────────────────────────────────────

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
        border: Border.all(color: color.withOpacity(0.6)),
      ),
      child: Text(
        estado.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// DELEGATE PARA TABBAR STICKY
// ─────────────────────────────────────────────────────────────────────────────

class _TabBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;
  const _TabBarDelegate(this.tabBar);

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(color: Colors.black, child: tabBar);
  }

  @override
  double get maxExtent => tabBar.preferredSize.height;
  @override
  double get minExtent => tabBar.preferredSize.height;
  @override
  bool shouldRebuild(covariant _TabBarDelegate oldDelegate) => false;
}

// ─────────────────────────────────────────────────────────────────────────────
// LISTA DE RESEÑAS
// ─────────────────────────────────────────────────────────────────────────────

class _ListaResenias extends StatelessWidget {
  final List<ReseniaBarbero> resenias;
  const _ListaResenias({required this.resenias});

  @override
  Widget build(BuildContext context) {
    if (resenias.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.star_border_rounded, color: Colors.white24, size: 64),
            SizedBox(height: 16),
            Text(
              'Aún no tienes reseñas',
              style: TextStyle(color: Colors.white38, fontSize: 16),
            ),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      itemCount: resenias.length,
      itemBuilder: (_, i) => _TarjetaResenia(resenia: resenias[i]),
    );
  }
}

class _TarjetaResenia extends StatelessWidget {
  final ReseniaBarbero resenia;
  const _TarjetaResenia({required this.resenia});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.amber.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: Colors.black,
                child: Text(
                  resenia.nombreCliente.isNotEmpty
                      ? resenia.nombreCliente[0].toUpperCase()
                      : '?',
                  style: const TextStyle(
                    color: Colors.orange,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  resenia.nombreCliente,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              // Estrellas
              Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(
                  5,
                  (i) => Icon(
                    i < resenia.puntuacion
                        ? Icons.star_rounded
                        : Icons.star_border_rounded,
                    color: Colors.amber,
                    size: 16,
                  ),
                ),
              ),
            ],
          ),
          if (resenia.comentario != null && resenia.comentario!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              resenia.comentario!,
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ],
          const SizedBox(height: 6),
          Text(
            '${resenia.creadoAt.day}/${resenia.creadoAt.month}/${resenia.creadoAt.year}',
            style: const TextStyle(color: Colors.white38, fontSize: 11),
          ),
        ],
      ),
    );
  }
}
