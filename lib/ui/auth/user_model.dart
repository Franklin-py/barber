class UserModel {
  final String? id;
  final String nombre;
  final String email;
  final String cedula;
  final String telefono;

  UserModel({
    this.id,
    required this.nombre,
    required this.email,
    required this.cedula,
    required this.telefono,
  });

  // Convierte el modelo a un mapa para enviarlo a Supabase
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nombre': nombre,
      'email': email,
      'cedula': cedula,
      'telefono': telefono,
    };
  }
}
