import 'package:hijri/hijri_calendar.dart';

import 'l10n.dart';

const String _western = '0123456789';
const String _eastern = '٠١٢٣٤٥٦٧٨٩';

/// تحويل الأرقام لعربية هندية لو المستخدم اختار كده.
String toDigits(String input, {required bool eastern}) {
  if (!eastern) return input;
  final StringBuffer buffer = StringBuffer();
  for (final int code in input.runes) {
    final int index = _western.indexOf(String.fromCharCode(code));
    buffer.write(index == -1 ? String.fromCharCode(code) : _eastern[index]);
  }
  return buffer.toString();
}

String _two(int value) => value.toString().padLeft(2, '0');

/// ساعة بصيغة 12 ساعة مع ص/م.
String clockTime(DateTime time, {required bool eastern, AppStrings? s}) {
  final int hour24 = time.hour;
  final int hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
  final bool pm = hour24 >= 12;
  final String suffix = (s != null && s.isArabic) ? (pm ? 'م' : 'ص') : (pm ? 'PM' : 'AM');
  final String text = '$hour12:${_two(time.minute)}';
  return '${toDigits(text, eastern: eastern)} $suffix';
}

/// ساعة:دقيقة بدون ص/م، للعدادات.
String clockDigits(DateTime time, {required bool eastern}) =>
    toDigits('${_two(time.hour)}:${_two(time.minute)}', eastern: eastern);

String countdown(int totalSeconds, {required bool eastern}) {
  final int seconds = totalSeconds < 0 ? 0 : totalSeconds;
  final int minutes = seconds ~/ 60;
  final int rest = seconds % 60;
  return toDigits('${_two(minutes)}:${_two(rest)}', eastern: eastern);
}

/// جمع عربي سليم: 1، 2، 3-10، 11+.
String arabicCount(int n, String singular, String dual, String few, String many) {
  if (n == 1) return singular;
  if (n == 2) return dual;
  if (n >= 3 && n <= 10) return '$n $few';
  return '$n $many';
}

String minutesPhrase(int minutes, AppStrings s) {
  if (!s.isArabic) return '$minutes ${minutes == 1 ? 'minute' : 'minutes'}';
  return arabicCount(minutes, 'دقيقة', 'دقيقتين', 'دقائق', 'دقيقة');
}

String hoursPhrase(int hours, AppStrings s) {
  if (!s.isArabic) return '$hours ${hours == 1 ? 'hour' : 'hours'}';
  return arabicCount(hours, 'ساعة', 'ساعتين', 'ساعات', 'ساعة');
}

/// «ساعتين و14 دقيقة» / «40 دقيقة» — للنص اللي بيقول للمستخدم فاضل قد إيه.
String durationPhrase(Duration duration, AppStrings s) {
  int minutes = duration.inMinutes;
  if (duration.inSeconds > 0 && minutes == 0) minutes = 1;
  final int hours = minutes ~/ 60;
  final int rest = minutes % 60;
  if (hours == 0) return minutesPhrase(minutes, s);
  if (rest == 0) return hoursPhrase(hours, s);
  final String joiner = s.isArabic ? ' و' : ' and ';
  return '${hoursPhrase(hours, s)}$joiner${minutesPhrase(rest, s)}';
}

const List<String> _arMonths = <String>[
  'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
  'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
];

const List<String> _enMonths = <String>[
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];

const List<String> _arWeekdays = <String>[
  'الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد',
];

const List<String> _enWeekdays = <String>[
  'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday',
];

String monthName(int month, AppStrings s) =>
    s.isArabic ? _arMonths[month - 1] : _enMonths[month - 1];

String weekdayName(DateTime date, AppStrings s) {
  final int index = date.weekday - 1;
  return s.isArabic ? _arWeekdays[index] : _enWeekdays[index];
}

String gregorianDate(DateTime date, AppStrings s, {required bool eastern}) {
  final String day = toDigits('${date.day}', eastern: eastern);
  final String year = toDigits('${date.year}', eastern: eastern);
  return '$day ${monthName(date.month, s)} $year';
}

/// التاريخ الهجري (أم القرى) مع تعديل اختياري بالأيام.
String hijriDate(DateTime date, AppStrings s, {required bool eastern, int offsetDays = 0}) {
  final DateTime shifted = date.add(Duration(days: offsetDays));
  try {
    HijriCalendar.language = s.isArabic ? 'ar' : 'en';
    final HijriCalendar hijri = HijriCalendar.fromDate(shifted);
    final String day = toDigits('${hijri.hDay}', eastern: eastern);
    final String year = toDigits('${hijri.hYear}', eastern: eastern);
    return '$day ${hijri.longMonthName} $year';
  } on Object {
    // خارج نطاق جدول أم القرى: بنعرض الميلادي بدل ما نقع.
    return gregorianDate(shifted, s, eastern: eastern);
  }
}

/// مفتاح يوم ثابت للعرض والتخزين، بصيغة yyyy-mm-dd.
String dayKey(DateTime date) => '${date.year.toString().padLeft(4, '0')}-'
    '${_two(date.month)}-${_two(date.day)}';

DateTime dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);
