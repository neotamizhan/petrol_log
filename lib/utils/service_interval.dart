/// Date arithmetic for "remind me again in N months".
library;

/// The calendar date [months] after [from], kept inside the target month
/// (31 January plus one month is the end of February).
DateTime addMonths(DateTime from, int months) {
  final lastDay = DateTime(from.year, from.month + months + 1, 0).day;
  return DateTime(
    from.year,
    from.month + months,
    from.day > lastDay ? lastDay : from.day,
  );
}

/// The month count that turns [from] into [to] exactly, or null.
int? wholeMonthsBetween(DateTime from, DateTime to) {
  final months = (to.year - from.year) * 12 + to.month - from.month;
  if (months <= 0) return null;
  return addMonths(from, months) == DateTime(to.year, to.month, to.day)
      ? months
      : null;
}

/// The closest month count to a gap someone picked by hand.
int nearestMonths(DateTime from, DateTime to) {
  final months = (to.difference(from).inDays / 30.44).round();
  return months < 1 ? 1 : months;
}
