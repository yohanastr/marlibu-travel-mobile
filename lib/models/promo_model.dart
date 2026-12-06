class PromoModel {
  final int id;
  final String code;
  final String name;
  final String? description;
  final String discountType; // 'percentage' atau 'fixed'
  final double discountValue;
  final double? maxDiscount;
  final double minPurchase;

  const PromoModel({
    required this.id,
    required this.code,
    required this.name,
    required this.description,
    required this.discountType,
    required this.discountValue,
    required this.maxDiscount,
    required this.minPurchase,
  });

  static double? _toDouble(dynamic value) {
    if (value == null) return null;
    return double.tryParse(value.toString());
  }

  factory PromoModel.fromJson(Map<String, dynamic> json) {
    return PromoModel(
      id: int.tryParse((json['id'] ?? '0').toString()) ?? 0,
      code: (json['promo_code'] ?? json['code'] ?? '').toString().trim(),
      name: (json['promo_name'] ?? json['name'] ?? '').toString().trim(),
      description: json['description']?.toString(),
      discountType: (json['discount_type'] ?? 'percentage').toString(),
      discountValue: _toDouble(json['discount_value']) ?? 0,
      maxDiscount: _toDouble(json['max_discount']),
      minPurchase: _toDouble(json['min_purchase']) ?? 0,
    );
  }

  static String _rupiah(double amount) {
    final str = amount.round().toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) buffer.write('.');
      buffer.write(str[i]);
    }
    return 'Rp $buffer';
  }

  /// Contoh: "Diskon 25% (maks. Rp 150.000)" atau "Diskon Rp 50.000"
  String get discountLabel {
    if (discountType == 'fixed') {
      return 'Diskon ${_rupiah(discountValue)}';
    }

    final percent = discountValue % 1 == 0
        ? discountValue.toInt().toString()
        : discountValue.toString();
    final base = 'Diskon $percent%';

    if (maxDiscount != null && maxDiscount! > 0) {
      return '$base (maks. ${_rupiah(maxDiscount!)})';
    }
    return base;
  }

  /// Teks kedua pada kartu promo di Home.
  String get subtitle => '$discountLabel · Kode: $code';
}