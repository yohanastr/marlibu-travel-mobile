import 'package:flutter/material.dart' show TimeOfDay;

class FormatHelper {
  FormatHelper._();

  static const List<String> _bulan = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  // 1200000 -> Rp 1.200.000
  static String rupiah(num amount) {
    final str = amount.round().toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      final reverseIndex = str.length - i;
      if (i > 0 && reverseIndex % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(str[i]);
    }
    return 'Rp $buffer';
  }

  // 20 Desember 2026
  static String tanggal(DateTime date) {
    return '${date.day} ${_bulan[date.month - 1]} ${date.year}';
  }

  // 2026-12-20 (format yang diminta backend)
  static String tanggalApi(DateTime date) {
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '${date.year}-$m-$d';
  }

  // 08:00 (format yang diminta backend)
  static String jamApi(TimeOfDay time) {
    final h = time.hour.toString().padLeft(2, '0');
    final m = time.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}