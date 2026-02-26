import 'package:flutter/material.dart';
import 'package:barber_shop/ui/auth/auth.dart';

class NuevaPasswordScreen extends StatefulWidget {
  const NuevaPasswordScreen({super.key});

  @override
  State<NuevaPasswordScreen> createState() => _NuevaPasswordScreenState();
}

class _NuevaPasswordScreenState extends State<NuevaPasswordScreen> {
  final _passController = TextEditingController();
  final _confirmController = TextEditingController();
  final _authService = AuthService();
  bool _cargando = false;
  bool _verPass = false;
  bool _verConfirm = false;

  @override
  void dispose() {
    _passController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text(
          'Nueva Contraseña',
          style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.black,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.orange),
      ),
      body: Padding(
        padding: const EdgeInsets.all(30.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.lock_reset, size: 80, color: Colors.orange),
            const SizedBox(height: 20),
            const Text(
              'Crea tu nueva contraseña',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Debe tener al menos 6 caracteres',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white54, fontSize: 14),
            ),
            const SizedBox(height: 30),

            // Campo contraseña
            TextField(
              controller: _passController,
              obscureText: !_verPass,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.grey[900],
                labelText: 'Nueva contraseña',
                labelStyle: const TextStyle(color: Colors.orange),
                prefixIcon: const Icon(Icons.vpn_key, color: Colors.orange),
                suffixIcon: IconButton(
                  icon: Icon(
                    _verPass ? Icons.visibility_off : Icons.visibility,
                    color: Colors.grey,
                  ),
                  onPressed: () => setState(() => _verPass = !_verPass),
                ),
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
            const SizedBox(height: 16),

            // Campo confirmar contraseña
            TextField(
              controller: _confirmController,
              obscureText: !_verConfirm,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.grey[900],
                labelText: 'Confirmar contraseña',
                labelStyle: const TextStyle(color: Colors.orange),
                prefixIcon: const Icon(
                  Icons.lock_outline,
                  color: Colors.orange,
                ),
                suffixIcon: IconButton(
                  icon: Icon(
                    _verConfirm ? Icons.visibility_off : Icons.visibility,
                    color: Colors.grey,
                  ),
                  onPressed: () => setState(() => _verConfirm = !_verConfirm),
                ),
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
              height: 52,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _cargando ? null : _actualizar,
                child: _cargando
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text(
                        'ACTUALIZAR CONTRASEÑA',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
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
    final pass = _passController.text.trim();
    final confirm = _confirmController.text.trim();

    if (pass.length < 6) {
      _snack('La contraseña debe tener al menos 6 caracteres', error: true);
      return;
    }

    if (pass != confirm) {
      _snack('Las contraseñas no coinciden', error: true);
      return;
    }

    setState(() => _cargando = true);

    final error = await _authService.actualizarNuevaPassword(pass);

    if (!mounted) return;
    setState(() => _cargando = false);

    if (error == null) {
      // Navegar al Login limpiando el historial
      Navigator.pushNamedAndRemoveUntil(context, 'Login', (route) => false);
      // Mostrar mensaje en la pantalla de Login usando un delay mínimo
      Future.delayed(const Duration(milliseconds: 300), () {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Contraseña actualizada. Inicia sesión.'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 4),
          ),
        );
      });
    } else {
      _snack('Error: $error', error: true);
    }
  }

  void _snack(String msg, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: error ? Colors.red : Colors.green[700],
        duration: const Duration(seconds: 4),
      ),
    );
  }
}
