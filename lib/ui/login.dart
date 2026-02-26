import 'package:flutter/material.dart';
import 'package:barber_shop/logic/login_logic.dart';

class Login extends StatefulWidget {
  const Login({super.key});
  static String id = 'Login';

  @override
  State<Login> createState() => _LoginState();
}

class _LoginState extends State<Login> {
  // La UI solo conoce la lógica a través de esta instancia
  final _logic = LoginLogic();

  final _emailController = TextEditingController();
  final _passController = TextEditingController();
  bool _cargando = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passController.dispose();
    super.dispose();
  }

  // ── Handlers de UI ────────────────────────────────────────────────────────

  Future<void> _onLoginPressed() async {
    if (_emailController.text.isEmpty || _passController.text.isEmpty) {
      _mostrarSnack('Por favor, completa todos los campos');
      return;
    }

    setState(() => _cargando = true);

    final resultado = await _logic.iniciarSesion(
      email: _emailController.text.trim(),
      password: _passController.text,
    );

    if (!mounted) return;
    setState(() => _cargando = false);

    if (resultado.tuvoError) {
      _mostrarSnack(resultado.error!, esError: true);
      return;
    }

    await _navegarSegunResultado(resultado);
  }

  Future<void> _onBiometriaPressed() async {
    final resultado = await _logic.iniciarSesionBiometrica();

    if (!mounted) return;

    if (resultado.cancelado) return;

    if (resultado.tuvoError) {
      _mostrarSnack(resultado.error!, esError: true);
      return;
    }

    await _navegarSegunResultado(resultado);
  }

  Future<void> _onRecuperarPasswordPressed() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      _mostrarSnack('Escribe tu correo para recuperarlo');
      return;
    }
    if (!email.contains('@')) {
      _mostrarSnack('Escribe un correo válido');
      return;
    }

    setState(() => _cargando = true);
    final error = await _logic.recuperarPassword(email);
    if (!mounted) return;
    setState(() => _cargando = false);

    if (error == null) {
      _mostrarSnack(
        '✅ Correo enviado. Revisa tu bandeja y sigue el enlace para cambiar tu contraseña.',
        esError: false,
      );
    } else {
      _mostrarSnack('Error: $error', esError: true);
    }
  }

  // ── Navegación ────────────────────────────────────────────────────────────

  Future<void> _navegarSegunResultado(LoginResult resultado) async {
    final ruta = _logic.rutaParaRol(resultado.rol!);

    if (ruta == null) {
      // admin_barbero: mostrar diálogo de selección de modo
      await _mostrarDialogoModo();
    } else {
      Navigator.pushReplacementNamed(context, ruta);
    }
  }

  Future<void> _mostrarDialogoModo() async {
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.grey[900],
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: Colors.orange.withOpacity(0.4),
              width: 1.5,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.person, color: Colors.orange, size: 36),
              ),
              const SizedBox(height: 16),
              const Text(
                '¿CÓMO DESEAS\nENTRAR?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Tienes acceso como Administrador\ny como Barbero',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.5),
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 28),
              _BotonModo(
                icono: Icons.admin_panel_settings_rounded,
                titulo: 'Administrador',
                subtitulo: 'Gestionar servicios, usuarios y estadísticas',
                color: Colors.orange,
                onTap: () {
                  Navigator.pop(context);
                  Navigator.pushReplacementNamed(context, 'Admin');
                },
              ),
              const SizedBox(height: 12),
              _BotonModo(
                icono: Icons.content_cut,
                titulo: 'Barbero',
                subtitulo: 'Ver y gestionar mis citas del día',
                color: Colors.greenAccent,
                onTap: () {
                  Navigator.pop(context);
                  Navigator.pushReplacementNamed(context, 'Barbero');
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Helpers de UI ─────────────────────────────────────────────────────────

  void _mostrarSnack(String mensaje, {bool esError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(mensaje),
        backgroundColor: esError ? Colors.red : Colors.green[700],
        duration: Duration(seconds: esError ? 4 : 6),
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────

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
              _InputEmail(size: size, controller: _emailController),
              const SizedBox(height: 20),
              _InputPassword(size: size, controller: _passController),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _onRecuperarPasswordPressed,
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
              _BotonLogin(
                size: size,
                cargando: _cargando,
                onPressed: _onLoginPressed,
              ),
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
              IconButton(
                icon: const Icon(Icons.fingerprint, size: 50),
                color: const Color.fromARGB(255, 247, 142, 4),
                onPressed: _onBiometriaPressed,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// WIDGETS PRIVADOS DE UI
// ─────────────────────────────────────────────────────────────────────────────

class _InputEmail extends StatelessWidget {
  final Size size;
  final TextEditingController controller;
  const _InputEmail({required this.size, required this.controller});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size.width * 0.8,
      child: TextField(
        controller: controller,
        keyboardType: TextInputType.emailAddress,
        style: const TextStyle(color: Colors.white),
        decoration: _inputDecoration(
          label: 'Correo electrónico',
          icono: Icons.email,
        ),
      ),
    );
  }
}

class _InputPassword extends StatelessWidget {
  final Size size;
  final TextEditingController controller;
  const _InputPassword({required this.size, required this.controller});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size.width * 0.8,
      child: TextField(
        controller: controller,
        obscureText: true,
        style: const TextStyle(color: Colors.white),
        decoration: _inputDecoration(
          label: 'Contraseña',
          icono: Icons.security_outlined,
        ),
      ),
    );
  }
}

class _BotonLogin extends StatelessWidget {
  final Size size;
  final bool cargando;
  final VoidCallback onPressed;
  const _BotonLogin({
    required this.size,
    required this.cargando,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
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
        onPressed: cargando ? null : onPressed,
        child: cargando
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
}

class _BotonModo extends StatelessWidget {
  final IconData icono;
  final String titulo;
  final String subtitulo;
  final Color color;
  final VoidCallback onTap;

  const _BotonModo({
    required this.icono,
    required this.titulo,
    required this.subtitulo,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.5), width: 1.5),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icono, color: color, size: 26),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titulo,
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitulo,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.5),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios, color: color, size: 16),
          ],
        ),
      ),
    );
  }
}

// ── Helper de decoración compartido ──────────────────────────────────────────

InputDecoration _inputDecoration({
  required String label,
  required IconData icono,
}) {
  return InputDecoration(
    prefixIcon: Icon(icono, color: Colors.grey[700]),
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
    labelText: label,
    labelStyle: const TextStyle(color: Color.fromARGB(255, 120, 120, 120)),
  );
}
