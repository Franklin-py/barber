import 'package:barber_shop/ui/screens/cliente.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:barber_shop/ui/login.dart';
import 'package:barber_shop/ui/registro.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://ruojsouodxplnyhewpev.supabase.co',
    anonKey: 'sb_publishable_AEA6OVLxhuPaREIWqLlc2w_w7zC2ONi',
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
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

          default:
            return MaterialPageRoute(builder: (_) => const Login());
        }
      },
    );
  }
}
