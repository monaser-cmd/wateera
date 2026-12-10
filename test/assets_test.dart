import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// الفونتات المعلنة في pubspec، والملفات اللي على القرص.
///
/// بنحرس حاجتين: (١) مفيش خط معلن وملفه مش موجود (التطبيق بيقع أول ما يرسم نص)،
/// (٢) مفيش خط ملفه موجود ومش مستخدم — ده كان بيحمّل ~٤٥٠ كيلو في الـAPK على الفاضي.
void main() {
  final String pubspec = File('pubspec.yaml').readAsStringSync();

  test('كل خط معلن في pubspec ملفه موجود', () {
    final Iterable<RegExpMatch> assets = RegExp(r'asset:\s*(\S+)').allMatches(pubspec);
    expect(assets, isNotEmpty);
    for (final RegExpMatch match in assets) {
      final String path = match.group(1)!;
      expect(File(path).existsSync(), isTrue, reason: 'مفيش ملف اسمه $path');
    }
  });

  test('مفيش خط عربي مش مستخدم في الـbundle', () {
    expect(pubspec.contains('Almarai'), isFalse,
        reason: 'Almarai مش مستخدم في الكود — وجوده في pubspec بيحمّله في الـAPK');
    expect(Directory('assets/fonts').listSync().whereType<File>().where(
          (File f) => f.path.toLowerCase().contains('almarai'),
        ), isEmpty);
  });

  test('مجموع الفونتات أقل من ٢ ميجا', () {
    final int bytes = Directory('assets/fonts')
        .listSync()
        .whereType<File>()
        .fold<int>(0, (int sum, File f) => sum + f.lengthSync());
    expect(bytes, lessThan(2 * 1024 * 1024));
  });
}
