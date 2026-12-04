/// Helper tanggal yang dipakai bersama oleh database dan UI.
library;

String twoDigits(int value) => value.toString().padLeft(2, '0');

/// Format penyimpanan database: `YYYY-MM-DD`.
String dayKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${twoDigits(date.month)}-${twoDigits(date.day)}';

/// Format bulan: `YYYY-MM`.
String monthKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${twoDigits(date.month)}';

DateTime monthStart(DateTime date) => DateTime(date.year, date.month);

DateTime startOfDay(DateTime date) => DateTime(date.year, date.month, date.day);

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

bool isSameMonth(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month;

int daysInMonth(DateTime month) => DateTime(month.year, month.month + 1, 0).day;

/// Nama hari pendek tanpa bergantung pada locale (fallback aman).
const List<String> kShortWeekdays = [
  'Sen',
  'Sel',
  'Rab',
  'Kam',
  'Jum',
  'Sab',
  'Min',
];

String shortWeekday(DateTime date) => kShortWeekdays[date.weekday - 1];

const List<String> kShortMonths = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

String shortMonth(DateTime date) => kShortMonths[date.month - 1];

const List<String> kLongMonths = [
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

String longMonth(DateTime date) => kLongMonths[date.month - 1];

String monthYearLabel(DateTime date) => '${longMonth(date)} ${date.year}';
