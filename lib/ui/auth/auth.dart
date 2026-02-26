import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:local_auth/local_auth.dart';

class AuthService {
  final _supabase = Supabase.instance.client;
  final LocalAuthentication _localAuth = LocalAuthentication();

  // ── LOGIN ─────────────────────────────────────────────────────────────────

  Future<String?> iniciarSesion({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );
      if (response.user != null) return null;
      return 'Error desconocido';
    } on AuthException catch (e) {
      return e.message;
    } catch (e) {
      return 'Ocurrió un error inesperado';
    }
  }

  // ── REGISTRO ──────────────────────────────────────────────────────────────

  /// Registra un usuario nuevo:
  /// 1. Crea la cuenta en auth
  /// 2. Obtiene el UUID del rol 'cliente' desde la tabla roles
  /// 3. Inserta en usuarios con rol_id correcto
  /// 4. Crea automáticamente el registro en clientes
  Future<String?> registrarUsuario({
    required String email,
    required String password,
    required String nombre,
    required String telefono,
    required String cedula,
  }) async {
    try {
      // 1. Crear cuenta en auth
      final response = await _supabase.auth.signUp(
        email: email,
        password: password,
      );

      if (response.user == null) return 'Error al crear la cuenta';

      final userId = response.user!.id;

      // 2. Obtener UUID del rol 'cliente'
      final rolData = await _supabase
          .from('roles')
          .select('id')
          .eq('nombre', 'cliente')
          .maybeSingle();

      if (rolData == null)
        return 'Error: rol cliente no encontrado en la base de datos';

      final rolClienteId = rolData['id'];

      // 3. Insertar en usuarios con rol_id UUID
      await _supabase.from('usuarios').insert({
        'id': userId,
        'nombre_completo': nombre,
        'email': email,
        'telefono': telefono,
        'cedula': cedula,
        'rol_id': rolClienteId,
      });

      // 4. Crear registro en tabla clientes automáticamente
      await _supabase.from('clientes').insert({'usuario_id': userId});

      return null; // éxito
    } on AuthException catch (e) {
      return 'Autenticación: ${e.message}';
    } on PostgrestException catch (e) {
      return 'Base de datos: ${e.message}';
    } catch (e) {
      return 'Error inesperado: $e';
    }
  }

  // ── RECUPERAR / CAMBIAR CONTRASEÑA ────────────────────────────────────────

  Future<String?> recuperarPassword(String email) async {
    try {
      await _supabase.auth.resetPasswordForEmail(
        email,
        redirectTo: 'io.supabase.barber://reset-callback/',
      );
      return null; // éxito
    } on AuthException catch (e) {
      return e.message;
    } catch (e) {
      return 'Error al enviar el correo de recuperación';
    }
  }

  Future<String?> actualizarNuevaPassword(String nuevaPassword) async {
    try {
      await _supabase.auth.updateUser(UserAttributes(password: nuevaPassword));
      return null;
    } on AuthException catch (e) {
      return e.message;
    } catch (e) {
      return 'Error al actualizar la contraseña';
    }
  }

  // ── BIOMETRÍA ─────────────────────────────────────────────────────────────

  Future<bool> autenticarConBiometria() async {
    try {
      final bool puedeCheckear =
          await _localAuth.canCheckBiometrics ||
          await _localAuth.isDeviceSupported();
      if (!puedeCheckear) return false;
      return await _localAuth.authenticate(
        localizedReason: 'Identifícate para entrar a CJ Barbershop',
      );
    } catch (e) {
      debugPrint('Error en biometría: $e');
      return false;
    }
  }

  // ── VALIDADORES ───────────────────────────────────────────────────────────

  static String? valNombre(String? v) =>
      (v == null || v.isEmpty) ? 'Campo obligatorio' : null;
  static String? valCorreo(String? v) =>
      (v == null || !v.contains('@')) ? 'Email inválido' : null;
  static String? valnumero(String? v) =>
      (v?.length != 7) ? 'Debe tener 7 dígitos' : null;
  static String? validarPassword(String? v) =>
      (v != null && v.length < 6) ? 'Mínimo 6 caracteres' : null;
  static String? valCedula(String? v) =>
      (v == null || v.isEmpty) ? 'Campo obligatorio' : null;
}
