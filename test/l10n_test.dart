import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wateera/core/l10n.dart';

/// الترجمة الإنجليزية لازم تكون كاملة، مش عربي متكرر ولا نص فاضي.
void main() {
  final String source = File('lib/core/l10n.dart').readAsStringSync();

  test('كل نص ليه نسخة إنجليزية مختلفة عن العربي', () {
    final RegExp pattern = RegExp(r"_t\(\s*'([^']*)'\s*,\s*'([^']*)'\s*\)", dotAll: true);
    final List<String> missing = <String>[];
    for (final RegExpMatch match in pattern.allMatches(source)) {
      final String ar = match.group(1)!;
      final String en = match.group(2)!;
      // عيّنات الأرقام ('123' / '١٢٣') هي نفس الفكرة في اللغتين، فمش ترجمة ناقصة.
      final bool sampleDigits = RegExp(r'^[0-9\u0660-\u0669]+$').hasMatch(ar.trim());
      if (sampleDigits) continue;
      if (en.trim().isEmpty || en == ar) missing.add(ar);
    }
    expect(missing, isEmpty, reason: 'نصوص من غير ترجمة: $missing');
  });

  test('مفيش نص إنجليزي فيه حروف عربية', () {
    final RegExp pattern = RegExp(r"_t\(\s*'([^']*)'\s*,\s*'([^']*)'\s*\)", dotAll: true);
    final RegExp arabic = RegExp(r'[\u0600-\u06FF]');
    final List<String> leaked = <String>[];
    for (final RegExpMatch match in pattern.allMatches(source)) {
      final String en = match.group(2)!;
      // عيّنات الأرقام العربية مقصودة في الواجهة العربية.
      if (RegExp(r'^[\u0660-\u0669]+$').hasMatch(en.trim())) continue;
      if (arabic.hasMatch(en)) leaked.add(en);
    }
    expect(leaked, isEmpty, reason: 'عربي جوّه النص الإنجليزي: $leaked');
  });

  test('الواجهة الإنجليزية بتترجم العناوين الأساسية', () {
    const AppStrings en = AppStrings(arabic: false);
    expect(en.appName, 'Wateera');
    expect(en.isArabic, isFalse);
    expect(en.navToday, 'Home');
    for (final String value in <String>[
      en.todaySessions,
      en.prayerLogTitle,
      en.blockedAppsTitle,
      en.backup,
      en.settings,
    ]) {
      expect(value.trim(), isNotEmpty);
    }
  });
}
