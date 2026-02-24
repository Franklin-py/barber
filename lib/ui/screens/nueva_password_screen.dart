import 'package:flutter/material.dart';
import 'package:barber_shop/ui/auth/auth.dart';

class NuevaPasswordScreen extends StatefulWidget {
  const NuevaPasswordScreen({super.key});

  @override
  State<NuevaPasswordScreen> createState() => _NuevaPasswordScreenState();
}

class _NuevaPasswordScreenState extends State<NuevaPasswordScreen> {
  final _passController = TextEditingController();
  final _authService = AuthService();
  bool _cargando = false;

  @override
  void dispose() {
    _passController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Nueva Contraseña'),
        backgroundColor: Colors.black,
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(30.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.lock_reset, size: 80, color: Colors.orange),
            const SizedBox(height: 20),
            const Text(
              'Ingresa tu nueva clave de acceso',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, fontSize: 18),
            ),
            const SizedBox(height: 30),
            TextField(
              controller: _passController,
              obscureText: true,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.grey[900],
                labelText: 'Contraseña nueva',
                labelStyle: const TextStyle(color: Colors.orange),
                prefixIcon: const Icon(Icons.vpn_key, color: Colors.orange),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: Colors.grey[700]!),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Colors.orange, width: 2),
                ),
              ),
            ),
            const SizedBox(height: 30),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: _cargando ? null : _actualizar,
                child: _cargando
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text(
                        'ACTUALIZAR Y ENTRAR',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          fontSize: 16,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _actualizar() async {
    // Validamos que no esté vacío y tenga largo mínimo
    if (_passController.text.trim().length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('La clave debe tener al menos 6 caracteres'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() => _cargando = true);

    // LLAMADA CORRECTA: Usamos actualizarNuevaPassword, NO recuperarPassword
    final error = await _authService.actualizarNuevaPassword(
      _passController.text.trim(),
    );

    if (error == null) {
      if (mounted) {
        // Limpiamos el historial de navegación y volvemos al Login
        Navigator.pushNamedAndRemoveUntil(context, 'Login', (route) => false);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              '¡Contraseña cambiada con éxito! Inicia sesión ahora.',
            ),
            backgroundColor: Colors.green,
          ),
        );
      }
    } else {
      setState(() => _cargando = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $error'), backgroundColor: Colors.red),
        );
      }
    }
  }
}
