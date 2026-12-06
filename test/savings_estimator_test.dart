import 'package:flutter_test/flutter_test.dart';
import 'package:kosku_finance/core/savings_estimator.dart';

void main() {
  group('estimateSavingsCompletionDate', () {
    final start = DateTime(2026, 12, 5);

    test('estimates daily contributions', () {
      final result = estimateSavingsCompletionDate(
        targetAmount: 1000000,
        savedAmount: 200000,
        contributionAmount: 200000,
        period: 'daily',
        from: start,
      );
      expect(result, DateTime(2026, 12, 9));
    });

    test('estimates weekly contributions', () {
      final result = estimateSavingsCompletionDate(
        targetAmount: 3000000,
        savedAmount: 1000000,
        contributionAmount: 500000,
        period: 'weekly',
        from: start,
      );
      expect(result, DateTime(2027, 1, 2));
    });

    test('clamps month end when estimating monthly contributions', () {
      final result = estimateSavingsCompletionDate(
        targetAmount: 2000000,
        savedAmount: 1000000,
        contributionAmount: 500000,
        period: 'monthly',
        from: DateTime(2027, 1, 31),
      );
      expect(result, DateTime(2027, 3, 31));
    });

    test('returns now when goal is already complete', () {
      expect(
        estimateSavingsCompletionDate(
          targetAmount: 1000000,
          savedAmount: 1000000,
          contributionAmount: 0,
          period: 'monthly',
          from: start,
        ),
        start,
      );
    });

    test('returns null when the target has not been entered', () {
      expect(
        estimateSavingsCompletionDate(
          targetAmount: 0,
          savedAmount: 0,
          contributionAmount: 100000,
          period: 'monthly',
          from: start,
        ),
        isNull,
      );
    });

    test('returns null when plan amount is unavailable', () {
      expect(
        estimateSavingsCompletionDate(
          targetAmount: 1000000,
          savedAmount: 0,
          contributionAmount: 0,
          period: 'monthly',
          from: start,
        ),
        isNull,
      );
    });
  });
}
