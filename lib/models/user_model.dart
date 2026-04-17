class UserModel {
  final String uid;
  final String email;
  final String role; // 'admin' o 'customer'

  UserModel({required this.uid, required this.email, required this.role});

  // Para convertir de Firestore a objeto Dart
  factory UserModel.fromMap(Map<String, dynamic> data, String id) {
    return UserModel(
      uid: id,
      email: data['email'] ?? '',
      role: data['role'] ?? 'customer', // Por defecto navegante
    );
  }

  // Para subir a Firestore
  Map<String, dynamic> toMap() => {
    'email': email,
    'role': role,
  };
}