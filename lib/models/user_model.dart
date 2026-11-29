class UserModel {
  final int id;
  final String name;
  final String? username;
  final String email;
  final String? phone;
  final String role;
  final String? avatarUrl;

  UserModel({
    required this.id,
    required this.name,
    this.username,
    required this.email,
    this.phone,
    required this.role,
    this.avatarUrl,
  });

  // Mengubah JSON dari backend menjadi Object Dart
  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: int.parse(json['id'].toString()),
      name: (json['name'] ?? '').toString(),
      username: json['username']?.toString(),
      email: (json['email'] ?? '').toString(),
      phone: json['phone']?.toString(),
      role: (json['role'] ?? 'user').toString(),
      avatarUrl: json['avatar_url']?.toString(),
    );
  }
}