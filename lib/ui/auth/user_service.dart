import 'package:supabase_flutter/supabase_flutter.dart';
import 'user_model.dart';

class UserService {
  static final _supabase = Supabase.instance.client;

  static Future<void> saveUser(UserModel user) async {
    await _supabase.from('usuarios').insert(user.toMap());
  }
}
