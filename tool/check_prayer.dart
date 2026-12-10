// ignore_for_file: avoid_print
import 'package:adhan/adhan.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

void dump(String label, double lat, double lon, String tzname, int y, int m, int d) {
  final loc = tz.getLocation(tzname);
  final coords = Coordinates(lat, lon);
  final params = CalculationMethod.egyptian.getParameters();
  final pt = PrayerTimes.utc(coords, DateComponents(y, m, d), params);
  String f(DateTime utc) {
    final t = tz.TZDateTime.from(utc, loc);
    return '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
  }
  print('$label $y-$m-$d  fajr=${f(pt.fajr)} sunrise=${f(pt.sunrise)} dhuhr=${f(pt.dhuhr)} asr=${f(pt.asr)} maghrib=${f(pt.maghrib)} isha=${f(pt.isha)}');
}

void main() {
  tzdata.initializeTimeZones();
  dump('Cairo', 30.0444, 31.2357, 'Africa/Cairo', 2026, 12, 10);
  dump('Cairo', 30.0444, 31.2357, 'Africa/Cairo', 2026, 6, 21);
  dump('Alex', 31.2001, 29.9187, 'Africa/Cairo', 2026, 12, 10);
  dump('Riyadh', 24.7136, 46.6753, 'Asia/Riyadh', 2026, 12, 10);
  dump('Makkah', 21.4225, 39.8262, 'Asia/Riyadh', 2026, 12, 10);
  dump('Dubai', 25.2048, 55.2708, 'Asia/Dubai', 2026, 12, 10);
  dump('London', 51.5072, -0.1276, 'Europe/London', 2026, 12, 10);
}
