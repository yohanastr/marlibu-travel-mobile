class TransportModel {
  final int id;
  final String name;
  final String plateNumber;
  final String? type;
  final int capacity;
  final double pricePerDay;
  final String? imageUrl;
  final String status;

  TransportModel({
    required this.id,
    required this.name,
    required this.plateNumber,
    this.type,
    required this.capacity,
    required this.pricePerDay,
    this.imageUrl,
    required this.status,
  });

  factory TransportModel.fromJson(Map<String, dynamic> json) {
    return TransportModel(
      id: int.tryParse(json['id'].toString()) ?? 0,
      name: (json['name'] ?? json['vehicle_name'] ?? 'Unit Armada').toString(),
      plateNumber: (json['plate_number'] ?? '-').toString(),
      type: json['type']?.toString(),
      capacity: int.tryParse(json['capacity'].toString()) ?? 0,
      pricePerDay: double.tryParse(
            (json['price_per_day'] ?? json['price'] ?? '0').toString(),
          ) ??
          0.0,
      imageUrl: json['image_url']?.toString(),
      status: (json['status'] ?? 'available').toString(),
    );
  }
}