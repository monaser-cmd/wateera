import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:wateera/core/clock.dart';
import 'package:wateera/data/models.dart';
import 'package:wateera/data/store.dart';
import 'package:wateera/services/home_widget.dart';
import 'package:wateera/state/app_state.dart';

/// ويدجت مزيف بيسجّل آخر حاجة اتبعتت للطبقة الأصلية.
class FakeHomeWidget extends HomeWidgetService {
  FakeHomeWidget() : super();

  Map<String, Object?>? last;

  @override
  Future<void> update({
    required String prayer,
    required String time,
    required String remaining,
    required String sessions,
    required int remainingMs,
  }) async {
    last = <String, Object?>{
      'prayer': prayer,
      'time': time,
      'remaining': remaining,
      'sessions': sessions,
      'remainingMs': remainingMs,
    };
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('الويدجت بياخد اللحظة المطلقة للصلاة مش نص جاهز', () async {
    final FakeHomeWidget widget = FakeHomeWidget();
    final AppState app = AppState(
      store: MemoryStore(<String, String>{
        'wateera.settings.v1': jsonEncode(const AppSettings(onboardingDone: true).toJson()),
      }),
      clock: FixedClock(DateTime.utc(2026, 12, 10, 9, 30)),
      homeWidget: widget,
      autoTick: false,
    );
    await app.init();

    expect(widget.last, isNotNull);
    final int? ms = widget.last!['remainingMs'] as int?;
    expect(ms, isNotNull);
    // نفس الباقي اللي التطبيق نفسه شايفه، بالمللي ثانية.
    final int expected = app.plan.untilNextPrayer.inMilliseconds;
    expect((ms! - expected).abs() <= 1000, isTrue,
        reason: 'الباقي في الويدجت ($ms) لازم يساوي الباقي في التطبيق ($expected)');
  });
}
