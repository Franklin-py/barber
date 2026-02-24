import 'package:flutter/material.dart';
import 'package:barber_shop/ui/auth/auth.dart';

class Login extends StatefulWidget {
  const Login({super.key});
  static String id = 'Login';

  @override
  State<Login> createState() => _LoginState();
}

class _LoginState extends State<Login> {
  // Instancia de nuestro servicio de lógica
  final AuthService _authService = AuthService();

  // Controladores de texto
  final _emailController = TextEditingController();
  final _passController = TextEditingController();

  bool _cargando = false;

  @override
  void dispose() {
    // Es vital liberar los controladores para evitar fugas de memoria
    _emailController.dispose();
    _passController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(30.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Logo con Hero
              const Hero(
                tag: 'logo_cj',
                child: Image(
                  image: AssetImage('assets/logo_cj.png'),
                  height: 150,
                ),
              ),

              const SizedBox(height: 30),

              const Text(
                'BIENVENIDO',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 20),

              // Campo de Email
              _crearInputEmail(size),

              const SizedBox(height: 20),

              // Campo de Contraseña
              _crearInputPassword(size),

              // Botón "¿Olvidaste tu contraseña?"
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () {
                    if (_emailController.text.isNotEmpty) {
                      _authService.recuperarPassword(_emailController.text);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Se ha enviado un correo de recuperación',
                          ),
                        ),
                      );
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Escribe tu correo para recuperarlo'),
                        ),
                      );
                    }
                  },
                  child: const Text(
                    '¿Olvidaste tu contraseña?',
                    style: TextStyle(
                      color: Color.fromARGB(255, 247, 142, 4),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // Botón de Login principal
              _crearBotonLogin(size),

              // Fila de Registro
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    '¿No tienes una cuenta?',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pushNamed(context, 'Registro'),
                    child: const Text(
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

              // Botón de Huella Biométrica
              IconButton(
                icon: const Icon(Icons.fingerprint, size: 50),
                color: const Color.fromARGB(255, 247, 142, 4),
                onPressed: () async {
                  bool exito = await _authService.autenticarConBiometria();
                  if (exito && mounted) {
                    Navigator.pushReplacementNamed(context, 'Cliente');
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- WIDGETS DE APOYO PARA LIMPIAR EL CÓDIGO ---

  Widget _crearInputEmail(Size size) {
    return SizedBox(
      width: size.width * 0.8,
      child: TextField(
        controller: _emailController,
        keyboardType: TextInputType.emailAddress,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          prefixIcon: Icon(Icons.email, color: Colors.grey[700]),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: Colors.grey[700]!, width: 2),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(
              color: Color.fromARGB(255, 247, 142, 4),
              width: 2,
            ),
          ),
          filled: true,
          fillColor: Colors.grey[900],
          labelText: 'Correo electrónico',
          labelStyle: const TextStyle(
            color: Color.fromARGB(255, 120, 120, 120),
          ),
        ),
      ),
    );
  }

  Widget _crearInputPassword(Size size) {
    return SizedBox(
      width: size.width * 0.8,
      child: TextField(
        controller: _passController,
        obscureText: true,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          prefixIcon: Icon(Icons.security_outlined, color: Colors.grey[700]),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: Colors.grey[700]!, width: 2),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(
              color: Color.fromARGB(255, 247, 142, 4),
              width: 2,
            ),
          ),
          filled: true,
          fillColor: Colors.grey[900],
          labelText: 'Contraseña',
          labelStyle: const TextStyle(
            color: Color.fromARGB(255, 120, 120, 120),
          ),
        ),
      ),
    );
  }

  Widget _crearBotonLogin(Size size) {
    return SizedBox(
      width: size.width * 0.8,
      height: 50,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color.fromARGB(255, 247, 142, 4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        onPressed: _cargando ? null : _ejecutarLogin,
        child: _cargando
            ? const CircularProgressIndicator(color: Colors.white)
            : const Text(
                'Login',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
      ),
    );
  }

  void _ejecutarLogin() async {
    if (_emailController.text.isEmpty || _passController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Por favor, completa todos los campos')),
      );
      return;
    }

    setState(() => _cargando = true);

    final error = await _authService.iniciarSesion(
      email: _emailController.text,
      password: _passController.text,
    );

    if (error == null) {
      if (mounted) Navigator.pushReplacementNamed(context, 'Cliente');
    } else {
      setState(() => _cargando = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error), backgroundColor: Colors.red),
        );
      }
    }
  }
}
