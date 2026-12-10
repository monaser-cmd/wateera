// مؤقت: تشخيص الخط الأصفر تحت النص.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wateera/core/brand.dart';

final GlobalKey key = GlobalKey();

Future<void> loadFont(String family, List<String> paths) async {
  final FontLoader loader = FontLoader(family);
  for (final String path in paths) {
    final Uint8List bytes = File(path).readAsBytesSync();
    loader.addFont(Future<ByteData>.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
}

void main() {
  setUpAll(() async {
    await loadFont('IBMPlexSansArabic', <String>[
      'assets/fonts/IBMPlexSansArabic-Regular.ttf',
      'assets/fonts/IBMPlexSansArabic-Medium.ttf',
      'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
      'assets/fonts/IBMPlexSansArabic-Bold.ttf',
    ]);
    await loadFont('NotoKufiArabic', <String>['assets/fonts/NotoKufiArabic-VF.ttf']);
    await loadFont('Inter', <String>['assets/fonts/Inter-VF.ttf']);
  });

  testWidgets('probe', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390 * 3, 500 * 3);
    tester.view.devicePixelRatio = 3;
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          home: Scaffold(
            backgroundColor: Brand.background,
            body: Directionality(
              textDirection: TextDirection.rtl,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('1 Brand.body', style: Brand.body(size: 16)),
                    Text('2 Brand.heading', style: Brand.heading(size: 16)),
                    Text('3 Brand.numbers', style: Brand.numbers(size: 16)),
                    const Text('4 plain', style: TextStyle(fontSize: 16)),
                    Text('5 family only', style: const TextStyle(fontFamily: 'IBMPlexSansArabic', fontSize: 16)),
                    Text('6 family+fallback', style: const TextStyle(fontFamily: 'IBMPlexSansArabic', fontFamilyFallback: <String>['NotoKufiArabic'], fontSize: 16)),
                    Text('7 arabic Brand.body', style: Brand.body(size: 16)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final RenderRepaintBoundary b = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final ByteData? bytes = await tester.runAsync<ByteData?>(() async {
      final ui.Image img = await b.toImage(pixelRatio: 2);
      return img.toByteData(format: ui.ImageByteFormat.png);
    });
    Directory('/tmp/shots').createSync(recursive: true);
    File('/tmp/shots/probe.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}
