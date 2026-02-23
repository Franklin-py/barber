import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'citas_logic.dart';

class Cliente extends StatefulWidget {
  const Cliente({super.key});

  @override
  State<Cliente> createState() => _ClienteState();
}

class _ClienteState extends State<Cliente> {
  final supabase = Supabase.instance.client;
  final CitasLogic _citasLogic = CitasLogic();

  final PageController _pageController = PageController(viewportFraction: 0.82);
  double _currentPage = 0.0;

  final List<Map<String, String>> cortes = [
    {
      "id": "REEMPLAZA-CON-ID-BUZZ-CUT",
      "nombre": "Buzz Cut",
      "imagen": "assets/buzz.jpeg",
      "precio": "10.00",
    },
    {
      "id": "REEMPLAZA-CON-ID-LOW-FADE",
      "nombre": "Low Fade",
      "imagen": "assets/low_fade.jpeg",
      "precio": "15.00",
    },
    {
      "id": "REEMPLAZA-CON-ID-BARBA",
      "nombre": "Barba Italiana",
      "imagen": "assets/barba.jpeg",
      "precio": "12.00",
    },
    {
      "id": "REEMPLAZA-CON-ID-POMPADOUR",
      "nombre": "Pompadour",
      "imagen": "assets/pompa.jpeg",
      "precio": "18.00",
    },
    {
      "id": "REEMPLAZA-CON-ID-MULLET",
      "nombre": "Mullet",
      "imagen": "assets/mullet.jpeg",
      "precio": "15.00",
    },
    {
      "id": "REEMPLAZA-CON-ID-MID-FADE",
      "nombre": "Mid Fade",
      "imagen": "assets/mid_fade.jpeg",
      "precio": "20.00",
    },
  ];

  @override
  void initState() {
    super.initState();
    _pageController.addListener(() {
      if (mounted) {
        setState(() {
          _currentPage = _pageController.page!;
        });
      }
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<String> _obtenerNombreUsuario() async {
    try {
      final user = supabase.auth.currentUser;
      if (user == null) return 'Usuario';

      final response = await supabase
          .from('usuarios')
          .select('nombre_completo')
          .eq('id', user.id)
          .maybeSingle();

      if (response != null && response['nombre_completo'] != null) {
        return response['nombre_completo'].toString();
      }
    } catch (e) {
      debugPrint("Error al obtener nombre de la base de datos: $e");
    }

    return supabase.auth.currentUser?.email?.split('@')[0] ?? 'Usuario';
  }

  void _mostrarHistorialCitas() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.grey[900],
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (context) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.6,
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const Text(
                "Mi Historial de Citas",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),
              Expanded(
                child: FutureBuilder<List<Map<String, dynamic>>>(
                  future: _citasLogic.obtenerHistorial(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(color: Colors.orange),
                      );
                    }

                    if (snapshot.hasError ||
                        !snapshot.hasData ||
                        snapshot.data!.isEmpty) {
                      return const Center(
                        child: Text(
                          "Aún no tienes citas registradas.",
                          style: TextStyle(color: Colors.white70, fontSize: 16),
                        ),
                      );
                    }

                    final citas = snapshot.data!;
                    return ListView.builder(
                      itemCount: citas.length,
                      itemBuilder: (context, index) {
                        final cita = citas[index];
                        final fecha = DateTime.parse(
                          cita['fecha_hora'],
                        ).toLocal();

                        Color estadoColor = Colors.orange;
                        if (cita['estado'] == 'confirmada')
                          estadoColor = Colors.green;
                        if (cita['estado'] == 'cancelada')
                          estadoColor = Colors.red;

                        int hora12 = fecha.hour > 12
                            ? fecha.hour - 12
                            : (fecha.hour == 0 ? 12 : fecha.hour);
                        String amPm = fecha.hour >= 12 ? 'PM' : 'AM';
                        String minutos = fecha.minute.toString().padLeft(
                          2,
                          '0',
                        );

                        return Card(
                          color: Colors.black,
                          shape: RoundedRectangleBorder(
                            side: BorderSide(
                              color: Colors.grey[800]!,
                              width: 1,
                            ),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          margin: const EdgeInsets.only(bottom: 12),
                          child: ListTile(
                            leading: const Icon(
                              Icons.calendar_month,
                              color: Colors.orange,
                              size: 30,
                            ),
                            title: Text(
                              "${fecha.day}/${fecha.month}/${fecha.year} - $hora12:$minutos $amPm",
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: Text(
                              "Estado: ${cita['estado'].toString().toUpperCase()}",
                              style: TextStyle(
                                color: estadoColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _mostrarDialogoReserva(
    String servicioId,
    String nombreServicio,
    String precio,
  ) {
    DateTime? fechaElegida;
    TimeOfDay? horaElegida;
    String? barberoIdElegido;
    bool isLoading = false;

    final List<Map<String, String>> listaBarberos = [
      {'id': 'id de carlos', 'nombre': 'Carlos'},
      {'id': 'id de miguel', 'nombre': 'Miguel'},
      {'id': 'id de jose', 'nombre': 'José'},
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.grey[900],
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 25.0,
                right: 25.0,
                top: 25.0,
                bottom: MediaQuery.of(context).viewInsets.bottom + 25.0,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    "Reservar: $nombreServicio",
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 5),
                  Text(
                    "Precio estimado: \$$precio",
                    style: const TextStyle(color: Colors.orange, fontSize: 16),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),

                  const Text(
                    "Elige tu barbero:",
                    style: TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    children: listaBarberos.map((barbero) {
                      return ChoiceChip(
                        label: Text(barbero['nombre']!),
                        selected: barberoIdElegido == barbero['id'],
                        onSelected: (selected) {
                          setModalState(() {
                            barberoIdElegido = selected ? barbero['id'] : null;
                          });
                        },
                        selectedColor: Colors.orange,
                        backgroundColor: Colors.black,
                        labelStyle: TextStyle(
                          color: barberoIdElegido == barbero['id']
                              ? Colors.black
                              : Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),

                  ElevatedButton.icon(
                    icon: const Icon(Icons.calendar_today, color: Colors.black),
                    label: Text(
                      fechaElegida == null
                          ? "Seleccionar Fecha (Lun - Sab)"
                          : "${fechaElegida!.day}/${fechaElegida!.month}/${fechaElegida!.year}",
                      style: const TextStyle(color: Colors.black),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                    ),
                    onPressed: () async {
                      final fecha = await showDatePicker(
                        context: context,
                        initialDate: DateTime.now().weekday == 7
                            ? DateTime.now().add(const Duration(days: 1))
                            : DateTime.now(),
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 30)),
                        selectableDayPredicate: (DateTime val) =>
                            val.weekday != 7,
                      );
                      if (fecha != null) {
                        setModalState(() => fechaElegida = fecha);
                      }
                    },
                  ),
                  const SizedBox(height: 15),

                  ElevatedButton.icon(
                    icon: const Icon(Icons.access_time, color: Colors.black),
                    label: Text(
                      horaElegida == null
                          ? "Seleccionar Hora (9 AM - 7 PM)"
                          : horaElegida!.format(context),
                      style: const TextStyle(color: Colors.black),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                    ),
                    onPressed: () async {
                      final hora = await showTimePicker(
                        context: context,
                        initialTime: const TimeOfDay(hour: 9, minute: 0),
                      );
                      if (hora != null) {
                        if (hora.hour >= 9 && hora.hour < 19) {
                          setModalState(() => horaElegida = hora);
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Por favor elige un horario entre 9:00 AM y 7:00 PM',
                              ),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      }
                    },
                  ),
                  const SizedBox(height: 30),

                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: isLoading
                        ? null
                        : () async {
                            if (barberoIdElegido == null ||
                                fechaElegida == null ||
                                horaElegida == null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Debes elegir barbero, fecha y hora',
                                  ),
                                  backgroundColor: Colors.red,
                                ),
                              );
                              return;
                            }

                            setModalState(() => isLoading = true);

                            final fechaHoraCombinada = DateTime(
                              fechaElegida!.year,
                              fechaElegida!.month,
                              fechaElegida!.day,
                              horaElegida!.hour,
                              horaElegida!.minute,
                            );

                            bool exito = await _citasLogic.agendarCita(
                              servicioId: servicioId,
                              barberoId: barberoIdElegido!,
                              fechaHora: fechaHoraCombinada,
                            );

                            setModalState(() => isLoading = false);

                            if (exito && mounted) {
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('¡Cita reservada con éxito!'),
                                  backgroundColor: Colors.green,
                                ),
                              );
                            } else if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Error al reservar en la base de datos.',
                                  ),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          },
                    child: isLoading
                        ? const CircularProgressIndicator(color: Colors.black)
                        : const Text(
                            "CONFIRMAR RESERVA",
                            style: TextStyle(
                              color: Colors.black,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = supabase.auth.currentUser;

    return Scaffold(
      backgroundColor: Colors.black,
      drawer: Drawer(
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
                future: _obtenerNombreUsuario(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Text(
                      "Cargando...",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    );
                  }
                  return Text(
                    snapshot.data ?? 'Usuario',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  );
                },
              ),
              accountEmail: Text(user?.email ?? 'correo@ejemplo.com'),
            ),
            ListTile(
              leading: const Icon(Icons.history, color: Colors.white),
              title: const Text(
                "Historial de Citas",
                style: TextStyle(color: Colors.white, fontSize: 16),
              ),
              onTap: () {
                Navigator.pop(context);
                _mostrarHistorialCitas();
              },
            ),
            const Spacer(),
            const Divider(color: Colors.white24),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.redAccent),
              title: const Text(
                "Cerrar Sesión",
                style: TextStyle(
                  color: Colors.redAccent,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              onTap: () async {
                await supabase.auth.signOut();
                if (mounted) {
                  Navigator.pushReplacementNamed(context, 'Login');
                }
              },
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
      appBar: AppBar(
        title: const Text(
          "CJ BARBERSHOP",
          style: TextStyle(letterSpacing: 3, fontWeight: FontWeight.w900),
        ),
        backgroundColor: Colors.black,
        foregroundColor: Colors.orange,
        elevation: 0,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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
            SizedBox(
              height: 480,
              child: PageView.builder(
                controller: _pageController,
                itemCount: cortes.length,
                itemBuilder: (context, index) {
                  double diferencia = _currentPage - index;
                  double escala = (1 - (diferencia.abs() * 0.12)).clamp(
                    0.85,
                    1.0,
                  );
                  return _cardCorte(
                    cortes[index]['id']!,
                    cortes[index]['nombre']!,
                    cortes[index]['imagen']!,
                    cortes[index]['precio']!,
                    escala,
                  );
                },
              ),
            ),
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
                children: [
                  _itemServicioExtra(
                    "REEMPLAZA-CON-ID-CORTE-CLASICO",
                    "Corte Clásico",
                    "8.00",
                    Icons.content_cut,
                  ),
                  _itemServicioExtra(
                    "REEMPLAZA-CON-ID-PERFILADO-BARBA",
                    "Perfilado de Barba",
                    "6.00",
                    Icons.face_retouching_natural,
                  ),
                  _itemServicioExtra(
                    "REEMPLAZA-CON-ID-LAVADO-PEINADO",
                    "Lavado y Peinado",
                    "5.00",
                    Icons.waves,
                  ),
                  _itemServicioExtra(
                    "REEMPLAZA-CON-ID-LIMPIEZA-FACIAL",
                    "Limpieza Facial",
                    "12.00",
                    Icons.clean_hands,
                  ),
                  _itemServicioExtra(
                    "REEMPLAZA-CON-ID-CEJAS",
                    "Cejas (Navaja)",
                    "4.00",
                    Icons.remove_red_eye_outlined,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _cardCorte(
    String id,
    String nombre,
    String imagen,
    String precio,
    double escala,
  ) {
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
            ClipRRect(
              borderRadius: BorderRadius.circular(35),
              child: Image.asset(
                imagen,
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity,
                alignment: Alignment.topCenter,
                errorBuilder: (context, error, stackTrace) => Container(
                  color: Colors.grey[850],
                  child: const Icon(
                    Icons.image_not_supported,
                    color: Colors.orange,
                    size: 50,
                  ),
                ),
              ),
            ),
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
                      Text(
                        "\$$precio",
                        style: const TextStyle(
                          color: Colors.orange,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      ElevatedButton(
                        onPressed: () =>
                            _mostrarDialogoReserva(id, nombre, precio),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.orange,
                          foregroundColor: Colors.black,
                          shape: const StadiumBorder(),
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                        ),
                        child: const Text(
                          "RESERVAR",
                          style: TextStyle(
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

  Widget _itemServicioExtra(
    String id,
    String titulo,
    String precio,
    IconData icono,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: BorderRadius.circular(15),
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.black,
          child: Icon(icono, color: Colors.orange, size: 20),
        ),
        title: Text(
          titulo,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              "\$$precio",
              style: const TextStyle(
                color: Colors.orange,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(width: 10),
            const Icon(Icons.chevron_right, color: Colors.grey),
          ],
        ),
        onTap: () => _mostrarDialogoReserva(id, titulo, precio),
      ),
    );
  }
}
