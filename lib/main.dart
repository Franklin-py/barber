import 'package:barber_shop/ui/screens/admin.dart';
import 'package:barber_shop/ui/screens/barbero.dart';
import 'package:barber_shop/ui/screens/cliente.dart';
import 'package:barber_shop/ui/screens/nueva_password_screen.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:barber_shop/ui/login.dart';
import 'package:barber_shop/ui/registro.dart';

// 1. Asegúrate de que esta llave esté fuera de cualquier clase
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://ruojsouodxplnyhewpev.supabase.co',
    anonKey: 'sb_publishable_AEA6OVLxhuPaREIWqLlc2w_w7zC2ONi',
  );
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  void initState() {
    super.initState();

    // 2. Escuchar eventos de Supabase con protección de navegación
    Supabase.instance.client.auth.onAuthStateChange.listen((data) {
      final AuthChangeEvent event = data.event;

      if (event == AuthChangeEvent.passwordRecovery) {
        // El microtask espera a que el árbol de widgets esté renderizado
        // evitando que la app se cierre por navegar "demasiado pronto"
        Future.microtask(() {
          navigatorKey.currentState?.pushNamed('NuevaPassword');
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      navigatorKey: navigatorKey, // <--- Fundamental
      title: 'CJ Barbershop',

      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: Colors.black,
        primaryColor: const Color.fromARGB(255, 247, 142, 4),
      ),

      initialRoute: 'Login',

      onGenerateRoute: (settings) {
        switch (settings.name) {
          case 'Login':
            return MaterialPageRoute(builder: (_) => const Login());

          case 'Registro':
            return PageRouteBuilder(
              settings: settings,
              pageBuilder: (_, __, ___) => const Registro(),
              transitionsBuilder: (_, animation, __, child) =>
                  FadeTransition(opacity: animation, child: child),
              transitionDuration: const Duration(milliseconds: 400),
            );

          case 'Cliente':
            return MaterialPageRoute(builder: (_) => const Cliente());

          case 'NuevaPassword':
            return MaterialPageRoute(
              builder: (_) => const NuevaPasswordScreen(),
            );
          case 'Admin':
            return MaterialPageRoute(builder: (_) => const Admin());
          case 'Barbero':
            return MaterialPageRoute(builder: (_) => const Barbero());

          default:
            return MaterialPageRoute(builder: (_) => const Login());
        }
      },
    );
  }
}
