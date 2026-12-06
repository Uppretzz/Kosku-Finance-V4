/// Calculates a calendar estimate for reaching a savings goal.
/// [contributionAmount] is the amount planned for each [period].
DateTime? estimateSavingsCompletionDate({
  required int targetAmount,
  required int savedAmount,
  required int contributionAmount,
  required String period,
  DateTime? from,
}) {
  if (targetAmount <= 0) return null;
  final remaining = targetAmount - savedAmount;
  if (remaining <= 0) return from ?? DateTime.now();
  if (contributionAmount <= 0) return null;

  final periods = (remaining / contributionAmount).ceil();
  final start = from ?? DateTime.now();
  switch (period) {
    case 'daily':
      return DateTime(
        start.year,
        start.month,
        start.day,
      ).add(Duration(days: periods));
    case 'weekly':
      return DateTime(
        start.year,
        start.month,
        start.day,
      ).add(Duration(days: periods * 7));
    case 'monthly':
      return _addMonthsClamped(start, periods);
    default:
      return null;
  }
}

DateTime _addMonthsClamped(DateTime date, int months) {
  final monthIndex = date.month - 1 + months;
  final year = date.year + monthIndex ~/ 12;
  final month = monthIndex % 12 + 1;
  final lastDay = DateTime(year, month + 1, 0).day;
  final day = date.day > lastDay ? lastDay : date.day;
  return DateTime(year, month, day, date.hour, date.minute, date.second);
}
