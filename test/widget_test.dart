import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wateera/app.dart';
import 'package:wateera/core/app_info.dart';
import 'package:wateera/core/clock.dart';
import 'package:wateera/data/models.dart';
import 'package:wateera/data/store.dart';
import 'package:wateera/services/prayer_engine.dart';
import 'package:wateera/state/app_state.dart';

import 'app_state_test.dart' show FakeQuietMode;

Future<AppState> pumpApp(
  WidgetTester tester, {
  AppSettings settings = const AppSettings(onboardingDone: true),
  DateTime? now,
  List<FocusSession> sessions = const <FocusSession>[],
}) async {
  // شاشة عالية في الاختبار عشان كل المحتوى يتبني من غير سكرول.
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  tester.view.physicalSize = const Size(1170, 6000);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final MemoryStore store = MemoryStore(<String, String>{
    'wateera.settings.v1': jsonEncode(settings.toJson()),
    if (sessions.isNotEmpty)
      'wateera.sessions.v1': jsonEncode(sessions.map((FocusSession s) => s.toJson()).toList()),
  });
  final AppState app = AppState(
    store: store,
    clock: FixedClock(now ?? DateTime.utc(2026, 12, 10, 7)),
    quietMode: FakeQuietMode(),
    autoTick: false,
  );
  await app.init();
  await tester.pumpWidget(WateeraApp(store: store, appState: app));
  await tester.pumpAndSettle();
  return app;
}

void main() {
  setUpAll(PrayerEngine.ensureTimezones);

  testWidgets('شاشة اليوم بتعرض الوقفة الجاية وزر الجلسة والمهام', (WidgetTester tester) async {
    await pumpApp(tester);

    expect(find.text('الرئيسية'), findsWidgets);
    expect(find.text('ابدأ جلسة تركيز'), findsOneWidget);
    expect(find.text('الظهر'), findsWidgets);
    expect(find.textContaining('متبقي'), findsOneWidget);
    expect(find.text('تركيز اليوم'), findsOneWidget);
    // قبل ما يختار: دعوة للاختيار، مش رقم لتطبيقات مش مختارة.
    expect(find.text('اختار التطبيقات'), findsWidgets);
    expect(find.text('مفيش مهام هنا. واحدة كفاية.'), findsOneWidget);
    expect(find.text('مفيش جلسات النهارده. مش مشكلة.'), findsOneWidget);
  });

  testWidgets('السجل الفاضي بيطمّن المستخدم مش بيحاسبه', (WidgetTester tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('الإحصائيات').last);
    await tester.pumpAndSettle();

    expect(find.text('الشهر لسه فاضي. أول جلسة النهارده تكفي.'), findsOneWidget);
    expect(find.text('أحسن يوم'), findsOneWidget);
  });

  testWidgets('التبديل للإنجليزي بيغيّر الواجهة كلها', (WidgetTester tester) async {
    final AppState app = await pumpApp(tester);

    await app.patchSettings((AppSettings s) => s.copyWith(arabic: false));
    await tester.pumpAndSettle();

    expect(find.text('Home'), findsWidgets);
    expect(find.text('Start a focus session'), findsOneWidget);
    expect(find.text('Dhuhr'), findsWidgets);
  });

  testWidgets('شاشة المواقيت بتعرض الطريقة والزوايا والقبلة', (WidgetTester tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('الفجر').first);
    await tester.pumpAndSettle();

    expect(find.text('الهيئة المصرية العامة للمساحة'), findsOneWidget);
    expect(find.textContaining('الفجر 19.5'), findsOneWidget);
    expect(find.text('القبلة'), findsOneWidget);
    expect(find.text('الشروق'), findsOneWidget);

    // الشاشة دي route لوحدها: لازم يبقى تحتها Material، وإلا MaterialApp
    // بيورّث ستايل الخط الأصفر المزدوج تحت كل نص (اللي المستخدم شافه على الجهاز).
    expect(
      find.ancestor(of: find.text('القبلة'), matching: find.byType(Material)),
      findsWidgets,
    );
  });

  testWidgets('الإعدادات بتعرض اللغة والأرقام والهدوء', (WidgetTester tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('الإعدادات').last);
    await tester.pumpAndSettle();

    Future<void> scrollTo(String text) async {
      for (int i = 0; i < 10; i++) {
        if (find.text(text).evaluate().isNotEmpty) return;
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -400));
        await tester.pumpAndSettle();
      }
    }

    // تفاصيل المواقيت بقت في شاشة لوحدها بدل ٢٥ صف في تمرير واحد.
    await tester.tap(find.text('تفاصيل المواقيت').last);
    await tester.pumpAndSettle();
    expect(find.text('إشعار وقت الصلاة'), findsOneWidget);
    expect(find.text('تنبيه قبل الأذان'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back).first);
    await tester.pumpAndSettle();

    await scrollTo('العربي');
    expect(find.text('العربي'), findsOneWidget);
    expect(find.text('١٢٣'), findsOneWidget);

    await scrollTo('التطبيقات الممنوعة');
    expect(find.text('الهدوء'), findsWidgets);
    expect(find.text('التطبيقات الممنوعة'), findsWidgets);

    await scrollTo('عن التطبيق');
    expect(find.text('عن التطبيق'), findsWidgets);
  });

  testWidgets('زر «استخدم موقعي» موجود ولو فشل بيقول للمستخدم يختار بنفسه',
      (WidgetTester tester) async {
    final AppState app = await pumpApp(tester);

    await tester.tap(find.text('الإعدادات').last);
    await tester.pumpAndSettle();

    expect(find.text('استخدم موقعي'), findsOneWidget);

    await tester.tap(find.text('استخدم موقعي'));
    await tester.pumpAndSettle();

    // مفيش قناة أصلية في الاختبار، فبنرجع «مش مدعوم» من غير ما نغيّر أي إعداد.
    expect(find.text('مش عارفين نجيب موقعك دلوقتي. اختار المدينة بنفسك.'), findsOneWidget);
    expect(app.settings.cityId, 'alexandria');
    expect(app.settings.useCustomLocation, isFalse);
  });

  testWidgets('شاشة التطبيقات الممنوعة بتعرض تطبيقات الجهاز وبتتحفظ', (WidgetTester tester) async {
    final AppState app = await pumpApp(tester);

    await tester.tap(find.text('الإعدادات').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('التطبيقات الممنوعة'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('التطبيقات الممنوعة'));
    await tester.pumpAndSettle();

    expect(find.text('تطبيق تجريبي'), findsOneWidget);
    expect(find.text('Sample app'), findsOneWidget);

    await tester.tap(find.text('تطبيق تجريبي'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('احفظ التغييرات'));
    await tester.pumpAndSettle();

    expect(app.settings.blockedPackages, <String>['com.example.one']);
    expect(find.text('الهدوء'), findsWidgets);
  });

  testWidgets('التهيئة بتظهر أول مرة وبعدها شاشة اليوم', (WidgetTester tester) async {
    final AppState app = await pumpApp(
      tester,
      settings: const AppSettings(),
    );

    expect(find.text('خمس وقفات في يومك. إحنا هنرتب اللي بينهم.'), findsOneWidget);

    await app.patchSettings((AppSettings s) => s.copyWith(onboardingDone: true));
    await tester.pumpAndSettle();
    expect(find.text('ابدأ جلسة'), findsOneWidget);
  });

  testWidgets('شاشة المواقيت فيها سهم رجوع بيرجع لليوم', (WidgetTester tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('الفجر').first);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.arrow_back), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(find.text('تركيز اليوم'), findsOneWidget);
  });

  testWidgets('الإصدار في الإعدادات جاي من الحزمة مش رقم مكتوب بالإيد', (WidgetTester tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('الإعدادات').last);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text(kAppVersionFallback), 200);
    expect(find.text(kAppVersionFallback), findsOneWidget);
    expect(find.text('1.0.0'), findsNothing);
  });

  testWidgets('الجلسة بتعرض طولها بدل كوبي الدفع القديم', (WidgetTester tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('ابدأ جلسة تركيز'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('45'));
    await tester.pumpAndSettle();

    expect(find.text('45 دقيقة تركيز'), findsOneWidget);
    expect(find.text('جلسة واحدة تكفي'), findsNothing);
  });

  testWidgets('الجلسة اللي بتتقفل بدري بتقول إن الوقت اتحفظ', (WidgetTester tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('ابدأ جلسة تركيز'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('45'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('اقفل الجلسة'));
    await tester.pumpAndSettle();

    expect(find.textContaining('اتقفلت بدري'), findsOneWidget);
    expect(find.textContaining('مش مشكلة'), findsNothing);
  });

  testWidgets('بدء الجلسة وتأكيد المهمة بيعملوا هابتيك', (WidgetTester tester) async {
    final List<String> haptics = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (MethodCall call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          haptics.add(call.arguments.toString());
        }
        return null;
      },
    );
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null));

    await pumpApp(tester);

    await tester.tap(find.text('ابدأ جلسة تركيز'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('45'));
    await tester.pumpAndSettle();
    expect(haptics, isNotEmpty);
  });

  testWidgets('الجلسة الشغالة بتفضل على شاشة اليوم وبتتفتح تاني', (WidgetTester tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('ابدأ جلسة تركيز'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('45'));
    await tester.pumpAndSettle();

    // الخروج من شاشة الجلسة زي زرار رجوع النظام.
    tester.state<NavigatorState>(find.byType(Navigator).last).pop();
    await tester.pumpAndSettle();

    expect(find.textContaining('جلسة شغالة'), findsOneWidget);

    await tester.tap(find.textContaining('جلسة شغالة'));
    await tester.pumpAndSettle();
    expect(find.text('45:00'), findsOneWidget);
  });

  testWidgets('مش بيبدأ جلسة جديدة فوق جلسة شغالة', (WidgetTester tester) async {
    final AppState app = await pumpApp(tester);

    await tester.tap(find.text('ابدأ جلسة تركيز'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('45'));
    await tester.pumpAndSettle();

    tester.state<NavigatorState>(find.byType(Navigator).last).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.text('ابدأ جلسة تركيز'));
    await tester.pumpAndSettle();

    expect(find.text('طول الجلسة'), findsNothing);
    expect(app.session.plannedMinutes, 45);
    expect(find.text('45:00'), findsOneWidget);
  });

  testWidgets('سجل الصلاة بيعلم الوقفة اللي وقتها دخل بس', (WidgetTester tester) async {
    final AppState app = await pumpApp(tester);

    expect(find.text('وقفاتك النهارده'), findsOneWidget);

    // الفجر دخل وقته، فالتعليم شغال.
    await tester.tap(find.byKey(const ValueKey<String>('prayer-mark-fajr')));
    await tester.pumpAndSettle();
    expect(app.isPrayedToday(PrayerKey.fajr), isTrue);

    // العشاء لسه ما جاش، فالضغط مبيعملش حاجة.
    await tester.tap(find.byKey(const ValueKey<String>('prayer-mark-isha')));
    await tester.pumpAndSettle();
    expect(app.isPrayedToday(PrayerKey.isha), isFalse);

    // ومفيش أي كلام عن إن حد فاته حاجة.
    expect(find.textContaining('فاتتك'), findsNothing);
  });
}
