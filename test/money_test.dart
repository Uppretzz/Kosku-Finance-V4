import 'package:flutter_test/flutter_test.dart';
import 'package:kosku_finance/core/money.dart';

void main() {
  group('Money helpers', () {
    test('parses digits as integer rupiah', () {
      expect(Money.parse('Rp 125.000'), 125000);
      expect(Money.parse('0'), 0);
      expect(Money.parse(''), 0);
    });

    test('formats rupiah without decimal places', () {
      expect(Money.format(125000), contains('125.000'));
      expect(Money.format(0), contains('0'));
    });

    test('uses compact units for large numbers', () {
      expect(Money.compact(1500000), contains('jt'));
      expect(Money.compact(2500000000), contains('M'));
    });
  });
}
