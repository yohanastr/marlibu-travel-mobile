class CustomerModel {
  final int id;
  final String name;
  final String? username;
  final String email;
  final String phone;
  final String? address;
  final String? avatarUrl;

  CustomerModel({
    required this.id,
    required this.name,
    this.username,
    required this.email,
    required this.phone,
    this.address,
    this.avatarUrl,
  });

  factory CustomerModel.fromJson(Map<String, dynamic> json) {
    return CustomerModel(
      id: int.parse(json['id'].toString()),
      name: (json['name'] ?? '').toString(),
      username: json['username']?.toString(),
      email: (json['email'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      address: json['address']?.toString(),
      avatarUrl: json['avatar_url']?.toString(),
    );
  }
}