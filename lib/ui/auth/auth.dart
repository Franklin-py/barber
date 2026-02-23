import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService {
  final _supabase = Supabase.instance.client;
  Future<String?> iniciarSesion({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );

      if (response.user != null) {
        return null;
      }
      return "Error desconocido";
    } on AuthException catch (e) {
      return e.message;
    } catch (e) {
      return "Ocurrió un error inesperado";
    }
  }

  Future<String?> registrarUsuario({
    required String email,
    required String password,
    required String nombre,
    required String telefono,
  }) async {
    try {
      final response = await _supabase.auth.signUp(
        email: email,
        password: password,
      );

      if (response.user != null) {
        await _supabase
            .from('usuarios')
            .insert({
              'id': response.user!.id,
              'nombre_completo': nombre,
              'email': email,
              'telefono': telefono,
              'rol': 'cliente',
            })
            .eq('id', response.user!.id);

        return null;
      }
    } catch (e) {
      return e.toString();
    }
    return 'Error';
  }

  static String? valNombre(String? value) {
    if (value == null || value.isEmpty) {
      return 'El nombre es obligatorio';
    }
    if (value.length < 3) {
      return 'El nombre debe tener al menos 3 caracteres';
    }
    return null;
  }

  static String? valCorreo(String? value) {
    if (value == null || value.isEmpty) {
      return 'El correo electronico es obligatorio';
    }
    final emailRegex = RegExp(r'^[^@]+@[^@]+\.[^@]+');
    if (!emailRegex.hasMatch(value)) {
      return 'Ingrese un correo electronico valido';
    }
    return null;
  }

  static String? valnumero(String? value) {
    if (value == null || value.isEmpty) {
      return 'El numero de telefono es obligatorio';
    }
    if (value.length != 10) {
      return 'El numero de telefono debe tener 10 digitos';
    }
    return null;
  }

  static String? validarPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'La contraseña es obligatoria';
    }
    if (value.length < 6) {
      return 'Usa al menos 6 caracteres';
    }
    return null;
  }
}
