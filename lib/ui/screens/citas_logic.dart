import 'package:supabase_flutter/supabase_flutter.dart';

class CitasLogic {
  final supabase = Supabase.instance.client;

  Future<bool> agendarCita({
    required String servicioId,
    required String barberoId,
    required DateTime fechaHora,
  }) async {
    try {
      final user = supabase.auth.currentUser;

      if (user == null) {
        throw Exception("No hay un usuario autenticado");
      }

      await supabase.from('citas').insert({
        'cliente_id': user.id,
        'barbero_id': barberoId,
        'servicio_id': servicioId,
        'fecha_hora': fechaHora.toUtc().toIso8601String(),
        'estado': 'pendiente',
      });

      return true;
    } catch (e) {
      print("Error detallado al agendar: $e");
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> obtenerHistorial() async {
    try {
      final user = supabase.auth.currentUser;

      if (user == null) {
        return [];
      }

      final response = await supabase
          .from('citas')
          .select()
          .eq('cliente_id', user.id)
          .order('fecha_hora', ascending: false);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print("Error al obtener historial: $e");
      return [];
    }
  }
}
