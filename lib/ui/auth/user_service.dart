import 'package:supabase_flutter/supabase_flutter.dart';
import 'user_model.dart';

class UserService {
  final _supabase = Supabase.instance.client;

  Future<UserModel?> getPerfilActual() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return null;

    try {
      final data = await _supabase
          .from('usuarios')
          .select()
          .eq('id', user.id)
          .single();

      return UserModel.fromMap(data, user.email ?? '');
    } catch (e) {
      return UserModel(
        id: user.id,
        nombre: user.userMetadata?['full_name'] ?? 'Cliente Nuevo',
        email: user.email ?? '',
      );
    }
  }

  Future<void> cerrarSesion() async {
    await _supabase.auth.signOut();
  }
}
