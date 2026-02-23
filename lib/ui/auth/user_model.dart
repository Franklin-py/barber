class UserModel {
  final String id;
  final String nombre;
  final String email;

  UserModel({required this.id, required this.nombre, required this.email});

  factory UserModel.fromMap(Map<String, dynamic> map, String email) {
    return UserModel(
      id: map['id'] ?? '',
      nombre: map['nombre'] ?? 'Usuario',
      email: email,
    );
  }
}
