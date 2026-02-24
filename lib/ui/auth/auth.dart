import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:local_auth/local_auth.dart';

class AuthService {
  final _supabase = Supabase.instance.client;
  final LocalAuthentication _localAuth = LocalAuthentication();

  static Future<User?> signUp({
    required String email,
    required String password,
  }) async {
    final AuthResponse res = await Supabase.instance.client.auth.signUp(
      email: email,
      password: password,
    );
    return res.user; // Retorna el usuario creado
  }

  // --- INICIO DE SESIÓN ---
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
      return "Error desconocido";
    } on AuthException catch (e) {
      return e.message;
    } catch (e) {
      return "Ocurrió un error inesperado";
    }
  }

  Future<String?> actualizarNuevaPassword(String nuevaPassword) async {
    try {
      await _supabase.auth.updateUser(UserAttributes(password: nuevaPassword));
      return null; // Éxito al actualizar
    } on AuthException catch (e) {
      return e.message;
    } catch (e) {
      return "Error al actualizar la contraseña";
    }
  }

  Future<bool> autenticarConBiometria() async {
    try {
      // Verificar si el hardware está listo
      final bool puedeCheckear =
          await _localAuth.canCheckBiometrics ||
          await _localAuth.isDeviceSupported();

      if (!puedeCheckear) return false;

      // Autenticación simple (Android gestionará los diálogos por defecto)
      return await _localAuth.authenticate(
        localizedReason: 'Identifícate para entrar a CJ Barbershop',
        // Si 'options' te da error, lo quitamos.
        // local_auth usará los valores por defecto que son seguros.
      );
    } catch (e) {
      debugPrint("Error en biometría: $e");
      return false;
    }
  }

  // --- ACTUALIZAR PASSWORD ---
  Future<void> recuperarPassword(String email) async {
    try {
      await _supabase.auth.resetPasswordForEmail(
        email,
        // Esta dirección debe ser EXACTAMENTE igual a la que pusiste en Supabase
        redirectTo: 'io.supabase.barber://reset-callback/',
      );
    } catch (e) {
      debugPrint("Error recovery: $e");
    }
  }

  // --- REGISTRO DE USUARIO ---
  Future<String?> registrarUsuario({
    required String email,
    required String password,
    required String cedula,
    required String nombre,
    required String telefono,
  }) async {
    try {
      final response = await _supabase.auth.signUp(
        email: email,
        password: password,
      );

      if (response.user != null) {
        await _supabase.from('usuarios').insert({
          'id': response.user!.id,
          'nombre_completo': nombre,
          'email': email,
          'telefono': telefono,
          'rol_id': 'cliente',
          'cedula': cedula,
        });
        return null;
      }
    } catch (e) {
      return e.toString();
    }
    return 'Error';
  }

  // --- VALIDADORES ESTÁTICOS ---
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
