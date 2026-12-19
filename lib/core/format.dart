import 'i18n.dart';

/// Digits stay Western in both languages so columns line up and a figure reads
/// the same on the phone as on the web invoice.
String formatNumber(num value, {int maxDecimals = 2}) {
  final negative = value < 0;
  var fixed = value.abs().toStringAsFixed(maxDecimals);
  if (fixed.contains('.')) fixed = fixed.replaceFirst(RegExp(r'\.?0+$'), '');
  final parts = fixed.split('.');
  final grouped = parts.first.replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+$)'),
    (m) => '${m[1]},',
  );
  final text = parts.length > 1 ? '$grouped.${parts[1]}' : grouped;
  return negative && text != '0' ? '-$text' : text;
}

const _monthsEn = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];
const _monthsAr = [
  'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', //
  'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
];
const _daysEn = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _daysAr = ['الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'];

extension Formatting on L10n {
  String money(num value) => arabic ? '${formatNumber(value)} ج.م' : '${formatNumber(value)} EGP';

  String month(DateTime d) => (arabic ? _monthsAr : _monthsEn)[d.month - 1];

  String weekday(DateTime d) => (arabic ? _daysAr : _daysEn)[d.weekday - 1];

  /// 12 Nov 2026
  String day(DateTime d) => '${d.day} ${month(d)} ${d.year}';

  /// Thu 12 Nov, or the word for a nearby day.
  String dayShort(DateTime d, {DateTime? now}) {
    final today = dateOnly(now ?? cairoNow());
    final diff = dateOnly(d).difference(today).inDays;
    if (diff == 0) return this.today;
    if (diff == 1) return tomorrow;
    if (diff == -1) return yesterday;
    final base = '${weekday(d)} ${d.day} ${month(d)}';
    return d.year == today.year ? base : '$base ${d.year}';
  }

  String dayIso(String? iso) {
    final parsed = parseDay(iso);
    return parsed == null ? '' : day(parsed);
  }

  String dayShortIso(String? iso) {
    final parsed = parseDay(iso);
    return parsed == null ? '' : dayShort(parsed);
  }

  /// Takes the API's 24-hour `HH:MM` and returns 9:30 AM or 9:30 ص.
  String clock(String? hhmm) {
    final minutes = parseClock(hhmm);
    if (minutes == null) return '';
    final hour = minutes ~/ 60;
    final minute = (minutes % 60).toString().padLeft(2, '0');
    final twelve = hour % 12 == 0 ? 12 : hour % 12;
    final period = hour < 12 ? this('AM', 'ص') : this('PM', 'م');
    return '$twelve:$minute $period';
  }

  /// "12 Nov, 9:30 AM" for a server timestamp, in clinic time.
  String moment(DateTime? stamp) {
    if (stamp == null) return '';
    final local = toCairo(stamp);
    final at = clock('${local.hour}:${local.minute}');
    return '${dayShort(local)}${this(', ', '، ')}$at';
  }

  String ago(DateTime? stamp, {DateTime? now}) {
    if (stamp == null) return '';
    final diff = (now ?? DateTime.now()).difference(stamp);
    if (diff.inMinutes < 1) return this('now', 'الآن');
    if (diff.inMinutes < 60) return this('${diff.inMinutes} min ago', 'منذ ${diff.inMinutes} دقيقة');
    if (diff.inHours < 24) return this('${diff.inHours} h ago', 'منذ ${diff.inHours} ساعة');
    return dayShort(toCairo(stamp));
  }

  String minutes(int value) => this('$value min', '$value دقيقة');

  String fileSize(num bytes) => bytes < 1024 * 1024
      ? '${formatNumber(bytes / 1024, maxDecimals: 0)} KB'
      : '${formatNumber(bytes / (1024 * 1024), maxDecimals: 1)} MB';
}

DateTime dateOnly(DateTime d) => DateTime.utc(d.year, d.month, d.day);

String isoDay(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime? parseDay(String? iso) {
  if (iso == null || iso.length < 10) return null;
  final d = DateTime.tryParse(iso.substring(0, 10));
  return d == null ? null : dateOnly(d);
}

/// Minutes since midnight for `HH:MM` or `HH:MM:SS`.
int? parseClock(String? hhmm) {
  if (hhmm == null) return null;
  final parts = hhmm.split(':');
  if (parts.length < 2) return null;
  final hour = int.tryParse(parts[0]);
  final minute = int.tryParse(parts[1]);
  if (hour == null || minute == null || hour > 23 || minute > 59) return null;
  return hour * 60 + minute;
}

// -----------------------------------------------------------------------------
// Clinic time. The API works in Cairo time, whatever the phone is set to.
// -----------------------------------------------------------------------------

DateTime toCairo(DateTime stamp) {
  final utc = stamp.toUtc();
  return utc.add(Duration(hours: _isCairoSummer(utc) ? 3 : 2));
}

DateTime cairoNow() => toCairo(DateTime.now());

String cairoToday() => isoDay(cairoNow());

/// Egypt moves to UTC+3 from the last Friday of April until the end of the
/// last Thursday of October.
bool _isCairoSummer(DateTime utc) {
  final start = _last(utc.year, 4, DateTime.friday).subtract(const Duration(hours: 2));
  final end = _last(utc.year, 10, DateTime.thursday).add(const Duration(hours: 21));
  return !utc.isBefore(start) && utc.isBefore(end);
}

DateTime _last(int year, int month, int weekday) {
  var day = DateTime.utc(year, month + 1, 0);
  while (day.weekday != weekday) {
    day = day.subtract(const Duration(days: 1));
  }
  return day;
}
