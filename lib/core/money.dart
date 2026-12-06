import 'package:intl/intl.dart';

class Money {
  static final NumberFormat _formatter = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp',
    decimalDigits: 0,
  );

  static String format(num value) => _formatter.format(value);
  static String compact(num value) {
    final absolute = value.abs();
    if (absolute >= 1000000000) {
      return 'Rp${(value / 1000000000).toStringAsFixed(1)} M';
    }
    if (absolute >= 1000000) {
      return 'Rp${(value / 1000000).toStringAsFixed(1)} jt';
    }
    if (absolute >= 1000) return 'Rp${(value / 1000).toStringAsFixed(0)} rb';
    return format(value);
  }

  static int parse(String value) =>
      int.tryParse(value.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
}
