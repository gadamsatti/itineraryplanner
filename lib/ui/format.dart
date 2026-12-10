// Small offline formatters (no locale data needed).

import '../data/models.dart';

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

String fmtDay(DateTime d) => '${d.day} ${_months[d.month - 1]}';
String fmtDayLong(DateTime d) => '${_weekdays[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]}';
String fmtDate(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';
String fmtWeekday(DateTime d) => _weekdays[d.weekday - 1];
String fmtMonth(DateTime d) => _months[d.month - 1];

String fmtRange(DateTime a, DateTime b) {
  if (a == b) return fmtDate(a);
  if (a.year == b.year && a.month == b.month) return '${a.day} – ${b.day} ${_months[a.month - 1]} ${a.year}';
  if (a.year == b.year) return '${fmtDay(a)} – ${fmtDay(b)} ${a.year}';
  return '${fmtDate(a)} – ${fmtDate(b)}';
}

String fmtMinutes(int m) {
  final h = m ~/ 60, min = m % 60;
  return '${h.toString().padLeft(2, '0')}:${min.toString().padLeft(2, '0')}';
}

String fmtTime(DateTime d) => fmtMinutes(d.hour * 60 + d.minute);
String fmtDateTime(DateTime d) => '${fmtDayLong(d)} · ${fmtTime(d)}';

String fmtDuration(Duration d) {
  final h = d.inHours, m = d.inMinutes % 60;
  if (h == 0) return '${m}m';
  return m == 0 ? '${h}h' : '${h}h ${m}m';
}

/// 12345.5 -> "12,345.50"; whole numbers drop the decimals.
String fmtNumber(double v, {bool forceDecimals = false}) {
  final neg = v < 0;
  v = v.abs();
  final whole = v.truncate();
  final cents = ((v - whole) * 100).round();
  final w = cents == 100 ? whole + 1 : whole;
  final c = cents == 100 ? 0 : cents;
  final digits = w.toString();
  final buf = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buf.write(',');
    buf.write(digits[i]);
  }
  final dec = (c != 0 || forceDecimals) ? '.${c.toString().padLeft(2, '0')}' : '';
  return '${neg ? '-' : ''}$buf$dec';
}

String money(Trip trip, double v) => '${v < 0 ? '-' : ''}${trip.currency}${fmtNumber(v.abs())}';

/// "in 12 days", "Day 3 of 7", "Ended 4 days ago".
String tripStatus(Trip trip, [DateTime? now]) {
  final today = dayOf(now ?? DateTime.now());
  if (today.isBefore(trip.startDate)) {
    final n = trip.startDate.difference(today).inDays;
    return n == 1 ? 'Starts tomorrow' : 'Starts in $n days';
  }
  if (!today.isAfter(trip.endDate)) {
    final n = today.difference(trip.startDate).inDays + 1;
    return 'Day $n of ${trip.dayCount}';
  }
  final n = today.difference(trip.endDate).inDays;
  return n == 1 ? 'Ended yesterday' : 'Ended $n days ago';
}

double? parseAmount(String s) {
  final t = s.replaceAll(',', '').trim();
  if (t.isEmpty) return 0;
  return double.tryParse(t);
}
