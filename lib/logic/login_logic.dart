import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:barber_shop/ui/auth/auth.dart';

/// Lógica de autenticación adaptada al esquema real:
/// - usuarios.rol_id es UUID → tabla roles(id, nombre)
/// - Para saber el rol hay que hacer join con roles
class LoginLogic {
  final AuthService _authService = AuthService();
  final _supabase = Supabase.instance.client;

  // ── Login con email/password ──────────────────────────────────────────────

  Future<LoginResult> iniciarSesion({
    required String email,
    required String password,
  }) async {
    final error = await _authService.iniciarSesion(
      email: email,
      password: password,
    );
    if (error != null) return LoginResult.error(error);
    return _obtenerRol();
  }

  // ── Login biométrico ──────────────────────────────────────────────────────

  Future<LoginResult> iniciarSesionBiometrica() async {
    final session = _supabase.auth.currentSession;
    if (session == null) {
      return LoginResult.error(
        'Inicia sesión con correo y contraseña la primera vez.',
      );
    }
    final exito = await _authService.autenticarConBiometria();
    if (!exito) return LoginResult.cancelado();
    return _obtenerRol();
  }

  // ── Recuperar contraseña ──────────────────────────────────────────────────

  Future<String?> recuperarPassword(String email) async {
    return await _authService.recuperarPassword(email);
  }

  // ── Obtener rol del usuario autenticado ───────────────────────────────────

  Future<LoginResult> _obtenerRol() async {
    try {
      final userId = _supabase.auth.currentUser!.id;

      // Join usuarios → roles para obtener el nombre del rol
      final data = await _supabase
          .from('usuarios')
          .select('roles!usuarios_rol_id_fkey(nombre)')
          .eq('id', userId)
          .maybeSingle();

      final rolNombre =
          (data?['roles'] as Map<String, dynamic>?)?['nombre'] ?? 'cliente';

      return LoginResult.exito(rolNombre);
    } catch (e) {
      return LoginResult.exito('cliente'); // fallback seguro
    }
  }

  // ── Ruta según rol ────────────────────────────────────────────────────────

  /// Retorna null si el rol es 'admin_barbero' (la UI muestra el diálogo).
  String? rutaParaRol(String rol) {
    switch (rol) {
      case 'admin':
        return 'Admin';
      case 'admin_barbero':
        return null;
      case 'barbero':
        return 'Barbero';
      default:
        return 'Cliente';
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// RESULTADO DE LOGIN
// ─────────────────────────────────────────────────────────────────────────────

class LoginResult {
  final String? rol;
  final String? error;
  final bool cancelado;

  const LoginResult._({this.rol, this.error, this.cancelado = false});

  factory LoginResult.exito(String rol) => LoginResult._(rol: rol);
  factory LoginResult.error(String msg) => LoginResult._(error: msg);
  factory LoginResult.cancelado() => LoginResult._(cancelado: true);

  bool get fueExitoso => rol != null;
  bool get tuvoError => error != null;
}
