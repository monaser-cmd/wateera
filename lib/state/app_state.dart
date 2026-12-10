import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:timezone/timezone.dart' as tz;

import '../core/clock.dart';
import '../core/format.dart';
import '../data/blocked_apps.dart';
import '../data/cities.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../services/prayer_engine.dart';
import '../services/backup.dart';
import '../services/home_widget.dart';
import '../services/location.dart';
import '../services/prayer_notifications.dart';
import '../services/quiet_mode.dart';
import '../services/sensors.dart';
import 'session_controller.dart';

/// حالة التطبيق: الإعدادات، الجلسات، المهام، وخطة اليوم.
class AppState extends ChangeNotifier {
  AppState({
    required this.store,
    Clock? clock,
    QuietModeService? quietMode,
    PrayerNotificationService? notifications,
    HomeWidgetService? homeWidget,
    LocationService? location,
    CompassService? compass,
    BackupService? backup,
    bool autoTick = true,
  })  : _clock = clock ?? const SystemClock(),
        _quiet = quietMode ?? PlatformQuietModeService(),
        _notifications = notifications ?? PlatformPrayerNotificationService(),
        _homeWidget = homeWidget ?? const HomeWidgetService(),
        _location = location ?? PlatformLocationService(),
        _compass = compass ?? PlatformCompassService(),
        _backup = backup ?? const BackupService() {
    session = SessionController(app: this, autoTick: autoTick);
    _quiet.attachEndHandler(() {
      if (session.isActive) session.end();
      stopQuiet();
    });
    if (autoTick) {
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) => tick());
    }
  }

  final AppStore store;
  final Clock _clock;
  final QuietModeService _quiet;
  final PrayerNotificationService _notifications;
  final HomeWidgetService _homeWidget;
  final LocationService _location;
  final CompassService _compass;
  final BackupService _backup;
  String? _widgetSignature;
  Timer? _ticker;

  late final SessionController session;

  AppSettings _settings = const AppSettings();
  List<FocusSession> _sessions = <FocusSession>[];
  List<DayTask> _tasks = <DayTask>[];
  QuietModeState _quietState = const QuietModeState(QuietStatus.unsupported);
  NotificationStatus _notificationStatus = NotificationStatus.unsupported;
  String? _notificationDayKey;
  PrayerMoment? _pendingPrayer;
  bool _ready = false;

  PrayerDay? _todayCache;
  PrayerDay? _tomorrowCache;
  String? _planCacheKey;
  DateTime? _lastAnnouncedInstant;

  AppSettings get settings => _settings;
  List<FocusSession> get sessions => List<FocusSession>.unmodifiable(_sessions);
  QuietModeState get quietState => _quietState;

  /// بوصلة الجهاز. الشاشة بتشترك فيها وبتفصل لما تتقفل.
  CompassService get compass => _compass;

  /// الباكدجات اللي الهدوء بيقفلها: اختيار المستخدم بالظبط.
  ///
  /// مفيش قائمة افتراضية متخيّلة: قبل ما يختار، الهدوء مش بيقفل حاجة، والشاشات
  /// بتقول «اختار التطبيقات» بدل ما تدّعي رقم.
  List<String> get blockedPackages =>
      List<String>.unmodifiable(_settings.blockedPackages);

  /// تطبيقات الجهاز اللي ليها أيقونة في اللانشر.
  Future<List<InstalledApp>> installedApps() => _quiet.listApps();

  /// بياخد موقع الجهاز ويحوّله لمدينة. لو المسافة بعيدة عن كل مدينة معروفة
  /// بنحفظ الإحداثيات نفسها كموقع مخصص، والمنطقة الزمنية بتاعة أقرب مدينة.
  ///
  /// لو الإذن مرفوض أو مفيش قراءة، الإعدادات ما بتتغيّرش خالص وبيرجع السبب
  /// للواجهة تقول للمستخدم يختار المدينة بنفسه.
  Future<LocationResult> useDeviceLocation() async {
    final LocationResult result = await _location.current();
    final LocationFix? fix = result.fix;
    if (result.outcome != LocationOutcome.resolved || fix == null) return result;

    final City nearest = nearestCity(fix.latitude, fix.longitude);
    final double km = distanceKm(
        fix.latitude, fix.longitude, nearest.latitude, nearest.longitude);
    final bool tooFar = km > 150;

    await patchSettings((AppSettings current) => current.copyWith(
          cityId: nearest.id,
          method: nearest.defaultMethod,
          useCustomLocation: tooFar,
          customLatitude: tooFar ? fix.latitude : null,
          customLongitude: tooFar ? fix.longitude : null,
        ));
    return result;
  }
  NotificationStatus get notificationStatus => _notificationStatus;
  bool get ready => _ready;
  PrayerMoment? get pendingPrayer => _pendingPrayer;
  DateTime get now => _clock.now();

  /// المدينة الفعّالة: مدينة السفر لو الوضع شغّال، وإلا مدينة الإعدادات.
  City get city {
    final City? travel = travelCity;
    return travel ?? resolveCity(_settings);
  }

  /// مدينة السفر، لو الوضع شغّال ولسه ماخلصش.
  City? get travelCity {
    final String? id = _settings.travelCityId;
    final String? untilRaw = _settings.travelUntil;
    if (id == null || untilRaw == null) return null;
    final DateTime? until = DateTime.tryParse(untilRaw);
    if (until == null) return null;
    final DateTime today = DateTime(now.year, now.month, now.day);
    if (today.isAfter(DateTime(until.year, until.month, until.day))) return null;
    return cityById(id);
  }

  bool get isTravelling => travelCity != null;

  DateTime? get travelUntilDate {
    final String? raw = _settings.travelUntil;
    if (raw == null) return null;
    return DateTime.tryParse(raw);
  }

  /// بيبدأ وضع السفر: مدينة مؤقتة لعدد أيام.
  Future<void> startTravel(String cityId, int days) async {
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime until = today.add(Duration(days: days - 1));
    await patchSettings((AppSettings current) => current.copyWith(
          travelCityId: cityId,
          travelUntil: dayKey(until),
        ));
  }

  Future<void> endTravel() async {
    // copyWith مش بيمسح القيم، فبنرجّع الإعدادات من JSON بعد ما نشيل حقول السفر.
    final Map<String, dynamic> json = _settings.toJson();
    json['travelCityId'] = null;
    json['travelUntil'] = null;
    await updateSettings(AppSettings.fromJson(json));
  }
  bool get isArabic => _settings.arabic;
  bool get easternDigits => _settings.easternDigits;

  /// خطة اليوم، محسوبة مرة واحدة لكل (مدينة + إعدادات + يوم).
  DayPlan get plan {
    final City resolved = city;
    final tz.TZDateTime cityNow = tz.TZDateTime.from(now, PrayerEngine.locationFor(resolved));
    final DateTime today = DateTime(cityNow.year, cityNow.month, cityNow.day);
    final String key = '${resolved.latitude}/${resolved.longitude}/'
        '${_settings.method.name}/${_settings.hanafiAsr}/'
        '${_settings.highLatitude.name}/${_settings.adjustments}/'
        '${today.toIso8601String()}';
    if (key != _planCacheKey) {
      _todayCache = PrayerEngine.dayFor(city: resolved, cityDate: today, settings: _settings);
      _tomorrowCache = PrayerEngine.dayFor(
        city: resolved,
        cityDate: today.add(const Duration(days: 1)),
        settings: _settings,
      );
      _planCacheKey = key;
    }
    return DayPlan(
      city: resolved,
      settings: _settings,
      now: now,
      today: _todayCache!,
      tomorrow: _tomorrowCache!,
    );
  }

  /// يوم العرض بتوقيت المدينة.
  DateTime get cityDate => plan.cityNow;

  Future<void> init() async {
    final String? rawSettings = await store.read(StoreKeys.settings);
    if (rawSettings != null && rawSettings.isNotEmpty) {
      try {
        _settings = AppSettings.fromJson(jsonDecode(rawSettings) as Map<String, dynamic>);
      } on Object {
        _settings = const AppSettings();
      }
    }
    final String? rawSessions = await store.read(StoreKeys.sessions);
    if (rawSessions != null && rawSessions.isNotEmpty) {
      try {
        final List<dynamic> decoded = jsonDecode(rawSessions) as List<dynamic>;
        _sessions = decoded
            .whereType<Map<String, dynamic>>()
            .map(FocusSession.fromJson)
            .toList(growable: true);
      } on Object {
        _sessions = <FocusSession>[];
      }
    }
    final String? rawTasks = await store.read(StoreKeys.tasks);
    if (rawTasks != null && rawTasks.isNotEmpty) {
      try {
        final List<dynamic> decoded = jsonDecode(rawTasks) as List<dynamic>;
        _tasks = decoded.whereType<Map<String, dynamic>>().map(DayTask.fromJson).toList(growable: true);
      } on Object {
        _tasks = <DayTask>[];
      }
    }
    await session.restoreRunning();
    await _carryUnfinishedTasks();
    await _loadPrayerMarks();
    _lastAnnouncedInstant = now;
    _quietState = await _quiet.status();
    _notificationStatus = await _notifications.status();
    _notificationDayKey = dayKey(cityDate);
    await syncPrayerNotifications();
    _pushTicker();
    _pushHomeWidget();
    _ready = true;
    notifyListeners();
  }

  void tick() {
    _detectPrayerArrival();
    _pushHomeWidget();
    _pushTicker();
    final String today = dayKey(cityDate);
    if (_notificationDayKey != null && _notificationDayKey != today) {
      _notificationDayKey = today;
      _carryUnfinishedTasks();
      syncPrayerNotifications();
    }
    notifyListeners();
  }

  void _detectPrayerArrival() {
    final DateTime current = now;
    final DayPlan currentPlan = plan;
    DateTime? latest;
    PrayerKey? latestKey;
    for (final MapEntry<PrayerKey, DateTime> entry in currentPlan.today.entries) {
      if (!entry.key.isPrayer) continue;
      if (!entry.value.isAfter(current)) {
        if (latest == null || entry.value.isAfter(latest)) {
          latest = entry.value;
          latestKey = entry.key;
        }
      }
    }
    if (latest == null || latestKey == null) return;
    final DateTime? last = _lastAnnouncedInstant;
    if (last == null) {
      _lastAnnouncedInstant = current;
      return;
    }
    if (latest.isAfter(last)) {
      _lastAnnouncedInstant = latest;
      _pendingPrayer = PrayerMoment(
        prayer: latestKey,
        instant: latest,
        cityTime: tz.TZDateTime.from(latest, PrayerEngine.locationFor(city)),
      );
      session.onPrayerArrival(latestKey);
    }
  }

  PrayerMoment? takePendingPrayer() {
    final PrayerMoment? value = _pendingPrayer;
    _pendingPrayer = null;
    return value;
  }

  Future<void> updateSettings(AppSettings next) async {
    final bool notificationsWereOn = _settings.prayerNotifications;
    _settings = next;
    _planCacheKey = null;
    await store.write(StoreKeys.settings, jsonEncode(next.toJson()));
    if (next.quietModeEnabled) {
      _quietState = await _quiet.status();
    }
    if (next.prayerNotifications) {
      await syncPrayerNotifications();
    } else if (notificationsWereOn) {
      await _notifications.cancelAll();
    }
    notifyListeners();
  }

  Future<void> patchSettings(AppSettings Function(AppSettings current) patch) =>
      updateSettings(patch(_settings));

  Future<void> addSession(FocusSession focusSession) async {
    _sessions = <FocusSession>[..._sessions, focusSession];
    await store.write(
      StoreKeys.sessions,
      jsonEncode(_sessions.map((FocusSession s) => s.toJson()).toList()),
    );
    notifyListeners();
  }

  /// سجل الصلاة: علامات بس. مفيش streaks ولا عدّاد فايت.
  List<PrayerMark> _prayerMarks = <PrayerMark>[];

  static const int _prayerMarkDays = 90;

  Future<void> _loadPrayerMarks() async {
    final String? raw = await store.read(StoreKeys.prayers);
    if (raw == null || raw.isEmpty) return;
    final List<PrayerMark> marks = <PrayerMark>[];
    try {
      final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
      for (final dynamic item in decoded) {
        if (item is! Map) continue;
        final PrayerMark? mark = PrayerMark.fromJson(Map<String, dynamic>.from(item));
        if (mark != null) marks.add(mark);
      }
    } on Object {
      return;
    }
    final DateTime cutoff = cityDate.subtract(const Duration(days: _prayerMarkDays));
    final String cutoffKey = dayKey(cutoff);
    final List<PrayerMark> kept =
        marks.where((PrayerMark m) => m.day.compareTo(cutoffKey) >= 0).toList();
    _prayerMarks = kept;
    if (kept.length != marks.length) await _savePrayerMarks();
  }

  Future<void> _savePrayerMarks() async {
    await store.write(
      StoreKeys.prayers,
      jsonEncode(_prayerMarks.map((PrayerMark m) => m.toJson()).toList()),
    );
  }

  bool isPrayedToday(PrayerKey prayer) {
    if (!prayer.isPrayer) return false;
    final String today = dayKey(cityDate);
    return _prayerMarks
        .any((PrayerMark m) => m.day == today && m.prayer == prayer);
  }

  /// ينفع يعلّم الوقفة دي؟ بس لو وقتها دخل. مفيش منع لصلاة فاتت.
  bool canMarkPrayed(PrayerKey prayer) {
    if (!prayer.isPrayer) return false;
    final PrayerDay today = plan.today;
    if (!today.has(prayer)) return false;
    return !today.time(prayer).isAfter(now);
  }

  Future<void> togglePrayed(PrayerKey prayer) async {
    if (!prayer.isPrayer) return;
    final String today = dayKey(cityDate);
    final bool marked = isPrayedToday(prayer);
    if (!marked && !canMarkPrayed(prayer)) return;
    if (marked) {
      _prayerMarks = _prayerMarks
          .where((PrayerMark m) => !(m.day == today && m.prayer == prayer))
          .toList();
    } else {
      _prayerMarks = <PrayerMark>[
        ..._prayerMarks,
        PrayerMark(day: today, prayer: prayer, at: now.millisecondsSinceEpoch),
      ];
    }
    await _savePrayerMarks();
    notifyListeners();
  }

  /// المهام اللي ما خلصتش من أيام فاتت بترحّل لليوم. المهمة اللي خلصت بتفضل
  /// في يومها (السجل بيحسبها هناك)، والمهمة اللي لسه قدّامها يوم ما بتتحركش.
  ///
  /// مفيش حذف ومفيش عدّاد «فايت»: نفس المهمة بتكمّل، وعشان كده المستخدم مش
  /// مضطر يعيد كتابتها كل يوم.
  Future<void> _carryUnfinishedTasks() async {
    final String today = dayKey(cityDate);
    bool changed = false;
    _tasks = _tasks.map((DayTask task) {
      if (task.done || task.day == today) return task;
      if (task.day.compareTo(today) > 0) return task;
      changed = true;
      return task.copyWith(day: today);
    }).toList(growable: true);
    if (changed) await _persistTasks();
  }

  Future<void> addTask(String title, PrayerKey segment) async {
    final DayTask task = DayTask(
      id: 'task-${DateTime.now().microsecondsSinceEpoch}',
      day: dayKey(cityDate),
      title: title,
      segment: segment,
    );
    _tasks = <DayTask>[..._tasks, task];
    await _persistTasks();
  }

  Future<void> toggleTask(String id) async {
    _tasks = _tasks
        .map((DayTask task) => task.id == id ? task.copyWith(done: !task.done) : task)
        .toList(growable: false);
    await _persistTasks();
  }

  Future<void> deleteTask(String id) async {
    _tasks = _tasks.where((DayTask task) => task.id != id).toList(growable: false);
    await _persistTasks();
  }

  Future<void> _persistTasks() async {
    await store.write(
      StoreKeys.tasks,
      jsonEncode(_tasks.map((DayTask task) => task.toJson()).toList()),
    );
    notifyListeners();
  }

  /// مهمة بالـid، لو لسه موجودة.
  DayTask? taskById(String id) {
    for (final DayTask task in _tasks) {
      if (task.id == id) return task;
    }
    return null;
  }

  List<DayTask> tasksForSegment(PrayerKey segment, {String? day}) {
    final String key = day ?? dayKey(cityDate);
    return _tasks
        .where((DayTask task) => task.day == key && task.segment == segment)
        .toList(growable: false);
  }

  List<FocusSession> sessionsForDay(DateTime date) {
    final String key = dayKey(date);
    return _sessions
        .where((FocusSession s) => dayKey(s.startedAt.toLocal()) == key)
        .toList(growable: false);
  }

  /// المجاني: جلسة واحدة في اليوم. وتيرة+ بتشيل الحد.
  /// مفيش دفع متعمّل، فمفيش حد مصطنع على عدد الجلسات.
  bool get canStartSession => true;

  /// نسخة كاملة من بيانات المستخدم كنص JSON.
  String exportBackup() => jsonEncode(<String, Object?>{
        'app': 'wateera',
        'schema': 1,
        'exportedAt': now.toIso8601String(),
        'settings': _settings.toJson(),
        'sessions': _sessions.map((FocusSession session) => session.toJson()).toList(),
        'tasks': _tasks.map((DayTask task) => task.toJson()).toList(),
      });

  /// بيحفظ النسخة على الجهاز ويرجع المسار (أو null لو الحفظ مش متاح هنا).
  Future<String?> saveBackup() async {
    final String stamp = dayKey(cityDate);
    return _backup.save(
      filename: 'wateera-$stamp.json',
      content: exportBackup(),
    );
  }

  /// استرجاع نسخة. بيرجع عدد الحاجات اللي رجعت، وبيرمي FormatException لو النص مش نسخة.
  Future<int> importBackup(String raw) async {
    final Object? decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('الملف مش نسخة وتيرة');
    }
    int restored = 0;
    final Object? rawSettings = decoded['settings'];
    if (rawSettings is Map<String, dynamic>) {
      _settings = AppSettings.fromJson(rawSettings);
      _planCacheKey = null;
      await store.write(StoreKeys.settings, jsonEncode(_settings.toJson()));
      restored += 1;
    }
    final Object? rawSessions = decoded['sessions'];
    if (rawSessions is List) {
      _sessions = rawSessions
          .whereType<Map<String, dynamic>>()
          .map(FocusSession.fromJson)
          .toList(growable: true);
      await store.write(
        StoreKeys.sessions,
        jsonEncode(_sessions.map((FocusSession session) => session.toJson()).toList()),
      );
      restored += _sessions.length;
    }
    final Object? rawTasks = decoded['tasks'];
    if (rawTasks is List) {
      _tasks = rawTasks
          .whereType<Map<String, dynamic>>()
          .map(DayTask.fromJson)
          .toList(growable: true);
      await _persistTasks();
      restored += _tasks.length;
    }
    if (restored == 0) {
      throw const FormatException('مفيش بيانات في النسخة دي');
    }
    _notificationDayKey = dayKey(cityDate);
    await syncPrayerNotifications();
    notifyListeners();
    return restored;
  }

  /// بيحدّث ويدجت الشاشة الرئيسية لما الصلاة الجاية أو الوقت أو عدد الجلسات يتغير.
  void _pushHomeWidget() {
    final DayPlan dayPlan = plan;
    final PrayerMoment next = dayPlan.nextPrayer;
    final int minutes = dayPlan.untilNextPrayer.inMinutes;
    final int safeMinutes = minutes < 0 ? 0 : minutes;
    final String time = clockTime(next.cityTime, eastern: _settings.easternDigits);
    final int sessions = sessionsForDay(cityDate)
        .where((FocusSession session) => session.completed)
        .length;
    final String signature =
        '${next.prayer.name}|$time|$safeMinutes|$sessions|${_settings.arabic}';
    if (signature == _widgetSignature) return;
    _widgetSignature = signature;
    final bool arabic = _settings.arabic;
    final String name = arabic ? _namesAr[next.prayer]! : _namesEn[next.prayer]!;
    final String remaining =
        arabic ? 'فاضل $safeMinutes دقيقة' : '$safeMinutes min left';
    final String sessionsLabel = arabic
        ? (sessions == 0 ? 'النهارده: مفيش جلسات لسه' : 'النهارده: $sessions جلسة')
        : 'Today: $sessions sessions';
    final int remainingMs = dayPlan.untilNextPrayer.inMilliseconds;
    _homeWidget.update(
      prayer: name,
      time: time,
      remaining: remaining,
      remainingMs: remainingMs < 0 ? 0 : remainingMs,
      sessions: sessionsLabel,
    );
  }

  /// يطلب إذن الإشعارات ويرجع النتيجة بعد ما المستخدم يقرر.
  Future<bool> requestNotificationPermission() async {
    final bool granted = await _notifications.requestPermission();
    _notificationStatus = await _notifications.status();
    notifyListeners();
    return granted;
  }

  Future<void> refreshNotificationStatus() async {
    _notificationStatus = await _notifications.status();
    notifyListeners();
  }

  /// بيضبط منبهات الصلاة لباقي النهارده وبكرة كلهم.
  String? _tickerSignature;
  bool _tickerSent = false;

  /// إشعار دائم صامت بالصلاة الجاية. بيتحدّث بس لما الصلاة أو وقتها يتغيّروا.
  Future<void> _pushTicker() async {
    if (!_settings.nextPrayerTicker) {
      // أول مرة بنبعت إلغاء على طول، عشان لو فيه إشعار قديم من تشغيل سابق
      // يختفي. بعد كده بنبعت بس لو كان فيه إشعار شغال.
      if (_tickerSignature == null && _tickerSent) return;
      _tickerSignature = null;
      _tickerSent = true;
      await _notifications.ticker(title: '', atMs: 0, enabled: false);
      return;
    }
    final DayPlan dayPlan = plan;
    final PrayerMoment next = dayPlan.nextPrayer;
    final bool arabic = _settings.arabic;
    final String name = arabic ? _namesAr[next.prayer]! : _namesEn[next.prayer]!;
    final String time = clockTime(next.cityTime, eastern: _settings.easternDigits);
    final String signature = '$name|$time|${next.cityTime.millisecondsSinceEpoch}|$arabic';
    if (signature == _tickerSignature) return;
    _tickerSignature = signature;
    _tickerSent = true;
    await _notifications.ticker(
      title: arabic ? '$name · $time' : '$name · $time',
      atMs: next.cityTime.millisecondsSinceEpoch,
      enabled: true,
    );
  }

  /// لو الإشعارات مقفولة، بيلغي أي منبه قديم.
  Future<void> syncPrayerNotifications() async {
    if (!_settings.prayerNotifications) {
      await _notifications.cancelAll();
      return;
    }
    final List<PrayerAlarmItem> items = _alarmItems();
    if (items.isEmpty) {
      await _notifications.cancelAll();
      return;
    }
    await _notifications.schedule(items);
    _notificationStatus = await _notifications.status();
  }

  /// كام يوم بنجدول لهم قدام. قبل كده كانوا يومين بس، فالإشعارات كانت
  /// بتموت بعد يومين لو التطبيق مقفل. عشرة أيام بتغطي فترة معقولة،
  /// وبتتجدد كل مرة التطبيق يفتح أو الجهاز يرجع يشتغل.
  static const int _alarmDays = 10;

  List<PrayerAlarmItem> _alarmItems() {
    final DayPlan dayPlan = plan;
    final DateTime nowTs = now;
    final DateTime cutoff = nowTs.add(const Duration(seconds: 45));
    final List<PrayerAlarmItem> items = <PrayerAlarmItem>[];
    for (int day = 0; day < _alarmDays; day++) {
      final Iterable<MapEntry<PrayerKey, DateTime>> entries;
      if (day == 0) {
        entries = dayPlan.today.entries;
      } else if (day == 1) {
        entries = dayPlan.tomorrow.entries;
      } else {
        entries = PrayerEngine.dayFor(
          city: city,
          cityDate: cityDate.add(Duration(days: day)),
          settings: _settings,
        ).entries;
      }
      // كل يوم له ٢٠ خانة: ١٠ للصلوات و١٠ للتنبيه اللي قبلها.
      final int base = day * 20;
      for (final MapEntry<PrayerKey, DateTime> entry in entries) {
        if (!entry.key.isPrayer) continue;
        if (!entry.value.isAfter(cutoff)) continue;
        items.add(_alarm(base + entry.key.index, entry.key, entry.value));
        if (_settings.adhanWarning) {
          final DateTime warnAt = entry.value.subtract(const Duration(minutes: 10));
          if (warnAt.isAfter(cutoff)) {
            items.add(_warningAlarm(base + 10 + entry.key.index, entry.key, warnAt));
          }
        }
      }
    }
    return items;
  }

  PrayerAlarmItem _alarm(int id, PrayerKey key, DateTime instant) {
    final bool arabic = _settings.arabic;
    final String name = arabic ? _namesAr[key]! : _namesEn[key]!;
    final DateTime cityTime =
        tz.TZDateTime.from(instant, PrayerEngine.locationFor(city));
    final String time = clockTime(cityTime, eastern: _settings.easternDigits);
    return PrayerAlarmItem(
      id: id,
      at: instant,
      title: arabic ? 'وقت $name' : 'Time for $name',
      body: arabic
          ? '$time · خد وقفة قصيرة، وبعدها كمّل.'
          : '$time · Take a short pause, then carry on.',
    );
  }

  PrayerAlarmItem _warningAlarm(int id, PrayerKey key, DateTime instant) {
    final bool arabic = _settings.arabic;
    final String name = arabic ? _namesAr[key]! : _namesEn[key]!;
    return PrayerAlarmItem(
      id: id,
      at: instant,
      title: arabic ? 'قبل الأذان ١٠ دقايق' : '10 minutes to adhan',
      body: arabic
          ? '$name بعد ١٠ دقايق · خلّص اللي في إيدك، والجلسة هتقف بهدوء.'
          : '$name in 10 minutes · Wrap up, the session will pause calmly.',
    );
  }

  static const Map<PrayerKey, String> _namesAr = <PrayerKey, String>{
    PrayerKey.fajr: 'الفجر',
    PrayerKey.sunrise: 'الشروق',
    PrayerKey.dhuhr: 'الظهر',
    PrayerKey.asr: 'العصر',
    PrayerKey.maghrib: 'المغرب',
    PrayerKey.isha: 'العشاء',
  };

  static const Map<PrayerKey, String> _namesEn = <PrayerKey, String>{
    PrayerKey.fajr: 'Fajr',
    PrayerKey.sunrise: 'Sunrise',
    PrayerKey.dhuhr: 'Dhuhr',
    PrayerKey.asr: 'Asr',
    PrayerKey.maghrib: 'Maghrib',
    PrayerKey.isha: 'Isha',
  };

  Future<void> refreshQuietStatus() async {
    _quietState = await _quiet.status();
    notifyListeners();
  }

  Future<bool> requestQuietAccess() async {
    final bool granted = await _quiet.requestAccess();
    _quietState = await _quiet.status();
    notifyListeners();
    return granted;
  }

  Future<bool> startQuiet(List<String> packages) async {
    final bool started = await _quiet.start(packages);
    _quietState = await _quiet.status();
    notifyListeners();
    return started;
  }

  Future<void> stopQuiet() async {
    await _quiet.stop();
    _quietState = await _quiet.status();
    notifyListeners();
  }

  /// بيانات السجل لشهر معيّن: كل يوم وعدد جلساته المكتملة.
  Map<String, int> monthActivity(int year, int month) {
    final Map<String, int> result = <String, int>{};
    for (final FocusSession s in _sessions) {
      final DateTime local = s.startedAt.toLocal();
      if (local.year != year || local.month != month) continue;
      if (!s.completed) continue;
      final String key = dayKey(local);
      result[key] = (result[key] ?? 0) + 1;
    }
    return result;
  }

  int sessionsInMonth(int year, int month) => _sessions.where((FocusSession s) {
        final DateTime local = s.startedAt.toLocal();
        return local.year == year && local.month == month && s.completed;
      }).length;

  int minutesInMonth(int year, int month) => _sessions
      .where((FocusSession s) {
        final DateTime local = s.startedAt.toLocal();
        return local.year == year && local.month == month && s.completed;
      })
      .fold<int>(0, (int sum, FocusSession s) => sum + (s.actualSeconds ~/ 60));

  @override
  void dispose() {
    _ticker?.cancel();
    session.dispose();
    super.dispose();
  }
}
