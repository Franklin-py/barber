import 'package:flutter/material.dart';
import 'package:barber_shop/ui/auth/auth.dart';

class Login extends StatefulWidget {
  const Login({super.key});
  static String id = 'Login';

  @override
  State<Login> createState() => _LoginState();
}

class _LoginState extends State<Login> {
  final AuthService _authService = AuthService();
  final _emailController = TextEditingController();
  final _passController = TextEditingController();
  bool _cargando = false;
  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return Scaffold(
      backgroundColor: Colors.black,

      body: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(30.0),
          child: Container(
            padding: EdgeInsets.all(10.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Hero(
                  tag: 'logo_cj',
                  child: Image(
                    image: AssetImage('assets/logo_cj.png'),
                    height: 150,
                  ),
                ),

                const SizedBox(height: 30),

                Text(
                  'BIENVENIDO',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 20),

                //email
                SizedBox(
                  width: size.width * 0.8,
                  child: TextField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    style: TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      prefixIcon: Icon(Icons.email, color: Colors.grey[700]),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: Colors.grey[700]!,
                          width: 2,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: const Color.fromARGB(255, 247, 142, 4),
                          width: 2,
                        ),
                      ),
                      filled: true,
                      fillColor: Colors.grey[900],

                      labelText: 'Correo electrónico',
                      labelStyle: TextStyle(
                        color: Color.fromARGB(255, 61, 61, 61),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onChanged: (value) => (),
                  ),
                ),
                const SizedBox(height: 20),
                //password
                SizedBox(
                  width: size.width * 0.8,
                  child: TextField(
                    controller: _passController,
                    keyboardType: TextInputType.text,
                    obscureText: true,
                    style: TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      prefixIcon: Icon(
                        Icons.security_outlined,
                        color: Colors.grey[700],
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: Colors.grey[700]!,
                          width: 2,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: const Color.fromARGB(255, 247, 142, 4),
                          width: 2,
                        ),
                      ),
                      filled: true,
                      fillColor: Colors.grey[900],
                      labelText: 'Contraseña',
                      labelStyle: TextStyle(
                        color: Color.fromARGB(255, 61, 61, 61),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onChanged: (value) => (),
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => (),
                    child: Text(
                      '¿Olvidaste tu contraseña?',
                      style: TextStyle(
                        color: Color.fromARGB(255, 247, 142, 4),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                //login button
                SizedBox(height: 20),
                SizedBox(
                  width: size.width * 0.8,
                  height: 50,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color.fromARGB(255, 247, 142, 4),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: _cargando
                        ? null
                        : () async {
                            if (_emailController.text.isEmpty ||
                                _passController.text.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Por favor, completa todos los campos',
                                  ),
                                ),
                              );
                              return;
                            }
                            setState(() {
                              _cargando = true;
                            });

                            final error = await _authService.iniciarSesion(
                              email: _emailController.text,
                              password: _passController.text,
                            );
                            if (error == null) {
                              if (mounted) {
                                Navigator.pushReplacementNamed(
                                  context,
                                  'Cliente',
                                );
                              }
                            } else {
                              // ERROR: Mostrar por qué falló y reactivar botón
                              setState(() => _cargando = false);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(error),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          },
                    child: Text(
                      'Login',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '¿No tienes una cuenta?',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    TextButton(
                      onPressed: () =>
                          (Navigator.pushNamed(context, 'Registro')),
                      child: Text(
                        'Regístrate',
                        style: TextStyle(
                          color: Color.fromARGB(255, 247, 142, 4),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                IconButton(
                  icon: const Icon(Icons.fingerprint, size: 40),
                  color: const Color.fromARGB(255, 247, 142, 4),
                  onPressed: () => print('Autenticación biométrica'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
