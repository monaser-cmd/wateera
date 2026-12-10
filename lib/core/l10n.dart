import 'package:flutter/widgets.dart';

/// نصوص التطبيق. العربي هو الأساس، والإنجليزي نسخة كاملة جنبه.
class AppStrings {
  const AppStrings({required this.arabic});

  final bool arabic;

  String _t(String ar, String en) => arabic ? ar : en;

  bool get isArabic => arabic;

  // العلامة
  String get appName => _t('وتيرة', 'Wateera');
  String get tagline => _t('يومك على وتيرة', 'Your day, in rhythm');
  String get storeLine => _t('خمس وقفات، والباقي شغل', 'Five pauses. The rest is work.');
  String get endorsedBy => _t('من VoidNest Studios', 'by VoidNest Studios');

  // التهيئة
  String get onboardingWelcome => _t('خمس وقفات في يومك. إحنا هنرتب اللي بينهم.',
      'Five pauses in your day. We will arrange what is between them.');
  String get onboardingWelcomeBody => _t(
      'وتيرة بتبني خطة يومك على أوقات الصلاة، وبتشغّل جلسات تركيز بتقفل اللي بيشتتك. من غير إعلانات، ومن غير ما نحسب عليك أيام فاتتك.',
      'Wateera builds your day around prayer times and runs focus sessions that quiet what distracts you. No ads, and we never count the days you missed.');
  String get onboardingCityTitle => _t('مدينتك', 'Your city');
  String get onboardingCityBody =>
      _t('المواقيت بتتحسب لموقعك. تقدر تعدّلها في أي وقت من الإعدادات.', 'Times are calculated for your location. You can change it any time in settings.');
  String get onboardingMethodTitle => _t('طريقة الحساب', 'Calculation method');
  String get onboardingMethodBody => _t(
      'كل طريقة بزوايا مختلفة للفجر والعشاء. اختار اللي بيتّبع في مسجدك، وتقدر تعدّل الدقايق بعدين.',
      'Each method uses different Fajr and Isha angles. Pick what your local mosque follows; you can adjust minutes later.');
  String get onboardingNotifTitle => _t('إشعارات الصلاة', 'Prayer notifications');
  String get onboardingNotifBody => _t(
      'إشعار هادي وقت كل صلاة، وتنبيه قبلها بعشر دقايق لو تحب. من غير صوت عالي ولا إعلانات.',
      'A quiet notification at each prayer, plus a ten-minute heads-up if you want. No loud sound, no ads.');
  String get onboardingNotifEnable => _t('فعّل الإشعارات', 'Turn on notifications');
  String get onboardingNotifGranted => _t('الإشعارات شغالة. تقدر تقفلها من الإعدادات في أي وقت.',
      'Notifications are on. You can turn them off in settings any time.');
  String get onboardingNotifDenied => _t(
      'ماشي، هنكمّل من غير إشعارات. تقدر تفتحها من الإعدادات لما تحب.',
      'Fine, we will carry on without notifications. You can enable them in settings later.');
  String get onboardingStart => _t('ابدأ', 'Start');
  String get next => _t('التالي', 'Next');
  String get skip => _t('تخطّي', 'Skip');

  // التنقل
  String get navToday => _t('الرئيسية', 'Home');
  String get navApps => _t('التطبيقات', 'Apps');
  String get navStats => _t('الإحصائيات', 'Stats');
  String get navLog => _t('وتيرتك', 'Your rhythm');
  String get navTimes => _t('المواقيت', 'Times');
  String get navSettings => _t('الإعدادات', 'Settings');

  // شاشة اليوم
  String get today => _t('اليوم', 'Today');
  String get nextPrayer => _t('الوقفة الجاية', 'Next pause');
  String get now => _t('الآن', 'Now');
  String get startSession => _t('ابدأ جلسة', 'Start a session');
  String get startFocus => _t('ابدأ جلسة تركيز', 'Start a focus session');
  String get focusToday => _t('تركيز اليوم', 'Focus today');
  String get sessionsCompleted => _t('جلسات مكتملة', 'completed sessions');
  String get blockedAppsClosed => _t('تطبيقات مغلقة', 'apps blocked');
  String get appsWord => _t('تطبيق', 'apps');
  String get blockedAppsHint => _t('بتتقفل وقت الهدوء', 'closed during quiet');
  String get remainingLabel => _t('متبقي', 'left');
  String get sessionLength => _t('طول الجلسة', 'Session length');
  String get minutesShort => _t('دقيقة', 'min');
  String get untilPrayer => _t('باقي', 'Left');
  String get tasksOfSegment => _t('مهامك في الفترة دي', 'Your tasks in this stretch');
  String get addTask => _t('أضف مهمة', 'Add a task');
  String get noTasks => _t('مفيش مهام هنا. واحدة كفاية.', 'Nothing here. One is enough.');
  String get taskHint => _t('مهمة واحدة صغيرة', 'One small task');
  String get todaySessions => _t('جلسات النهارده', 'Today\'s sessions');
  String get noSessionsToday => _t('مفيش جلسات النهارده. مش مشكلة.', 'No sessions today. That is fine.');
  String get quietOn => _t('الهدوء شغّال', 'Quiet is on');
  String get quietOff => _t('الهدوء مقفول', 'Quiet is off');
  String get quietUnsupported => _t('الهدوء مش متاح على الجهاز ده', 'Quiet mode is not available on this device');
  String get prayerTimeReached => _t('دخل وقت الصلاة', 'Prayer time');

  // الجلسة
  String get session => _t('جلسة', 'Session');
  String get sessionRunning => _t('الجلسة شغّالة', 'Session running');
  String get sessionPaused => _t('الجلسة متوقفة', 'Session paused');
  String get pause => _t('وقّف مؤقتًا', 'Pause');
  String get resume => _t('كمّل', 'Resume');
  String get endSession => _t('اقفل الجلسة', 'End session');
  String get sessionDone => _t('خلصت. سجّلها في وتيرتك.', 'Done. Saved to your rhythm.');
  String get sessionDoneTitle => _t('الجلسة كملت', 'Session complete');
  String get sessionStoppedTitle => _t('الجلسة اتقفلت', 'Session ended');
  String get backToToday => _t('رجوع لليوم', 'Back to today');
  String get focusFor => _t('هتركّز لمدة', 'Focus for');
  String get focusWord => _t('تركيز', 'of focus');
  String get sessionRunningCard => _t('جلسة شغالة', 'Session running');
  String get nextPrayerTicker => _t('الصلاة الجاية على شاشة القفل', 'Next prayer on the lock screen');
  String get nextPrayerTickerBody => _t(
      'إشعار دائم صامت بالصلاة الجاية والوقت الباقي عليها. من غير صوت.',
      'A silent ongoing notification with the next prayer and the time left. No sound.');
  String get prayerLogTitle => _t('وقفاتك النهارده', 'Your pauses today');
  String get prayerLogHint =>
      _t('علّم الوقفة لما تصلّي. من غير عدّاد ومن غير لوم.', 'Mark a pause once you pray it. No counters, no guilt.');
  String get openSession => _t('افتح الجلسة', 'Open session');
  String get sessionStopsAtAdhan =>
      _t('الجلسة بتقف لوحدها مع الأذان، وبتكمّل من نفس المكان بعده.', 'The session pauses by itself at the adhan and picks up right after.');
  String get sessionEndedEarly =>
      _t('الجلسة اتقفلت بدري، والوقت اللي اتعمل اتحفظ.', 'You ended early. The time you did is saved.');
  String get adhanStopped => _t('الأذان. الجلسة اتوقفت — هترجع من نفس المكان.',
      'Adhan. The session paused; it resumes from the same place.');
  String get continueWhereYouLeft => _t('كمّل من حيث ما وقفت', 'Continue where you left off');
  String get prayerMode => _t('وقفة', 'Pause for prayer');
  String get prayerModeBody => _t('الشاشة هتفضل هادية لحد ما تخلص.', 'The screen stays quiet until you are done.');
  String get emergency => _t('طارئ', 'Emergency');
  String get sessionMinutesLeft => _t('فاضل', 'Remaining');

  // المواقيت
  String get prayerTimes => _t('مواقيت النهارده', 'Today\'s times');
  String get prayerTimesDetails => _t('تفاصيل المواقيت', 'Times details');
  String get prayerSection => _t('الصلاة', 'Prayer');
  String get fajr => _t('الفجر', 'Fajr');
  String get sunrise => _t('الشروق', 'Sunrise');
  String get dhuhr => _t('الظهر', 'Dhuhr');
  String get asr => _t('العصر', 'Asr');
  String get maghrib => _t('المغرب', 'Maghrib');
  String get isha => _t('العشاء', 'Isha');
  String get qibla => _t('القبلة', 'Qibla');
  String get qiblaHint => _t('درجة من الشمال', 'degrees from north');
  String get prayerTimesEstimated => _t(
      'الشمس مش بتطلع أو مش بتغيب في المكان ده النهارده، فالمواقيت محسوبة على أقرب خط عرض فيه شروق وغروب — دي مواقيت تقديرية.',
      'The sun does not rise or set here today, so these times are calculated at the nearest latitude that has a sunrise and sunset — treat them as estimates.');
  String get decreaseValue => _t('قلّل', 'Decrease');
  String get increaseValue => _t('زوّد', 'Increase');
  String get previousMonth => _t('الشهر اللي فات', 'Previous month');
  String get nextMonth => _t('الشهر اللي جاي', 'Next month');
  String get focusOnTask => _t('جلسة على المهمة دي', 'Focus on this task');
  String get workingOn => _t('بتشتغل على', 'Working on');
  String get qiblaNoCompass => _t('مفيش بوصلة في الجهاز. الرقم فوق كفاية.',
      'No compass on this device. The number above is enough.');
  String get qiblaLevelHint => _t('قرّب الموبايل من الأفق عشان البوصلة تظبط.',
      'Hold the phone closer to level so the compass settles.');
  String get method => _t('طريقة الحساب', 'Calculation method');
  String get methodNote => _t(
      'المواقيت محسوبة فلكيًا بإحداثيات مدينتك وزوايا الطريقة المختارة. الفارق عن مسجدك ممكن يكون دقيقة أو دقيقتين، وعشان كده فيه تعديل يدوي بالدقايق.',
      'Times are calculated astronomically from your city\'s coordinates and the chosen method\'s angles. Your mosque may differ by a minute or two, which is why minute adjustments exist.');
  String get asrMadhab => _t('مذهب العصر', 'Asr madhab');
  String get shafi => _t('الشافعي (ظل مثل الشيء)', 'Shafi (shadow equals object)');
  String get hanafi => _t('الحنفي (ضعف الشيء)', 'Hanafi (double shadow)');
  String get adjustments => _t('تعديل بالدقايق', 'Minute adjustments');
  String get adjustmentsNote => _t('زي ما المسجد المحلي بيعمل.', 'The way a local mosque does it.');
  String get highLatitude => _t('قاعدة خطوط العرض العالية', 'High latitude rule');
  String get middleOfNight => _t('منتصف الليل', 'Middle of the night');
  String get seventhOfNight => _t('سُبع الليل', 'One seventh of the night');
  String get twilightAngle => _t('زاوية الشفق', 'Twilight angle');
  String get hijriOffset => _t('تعديل التاريخ الهجري', 'Hijri date offset');
  String get days => _t('يوم', 'day');

  // السجل
  String get yourRhythm => _t('وتيرتك', 'Your rhythm');
  String get thisMonth => _t('الشهر ده', 'This month');
  String get sessionsCount => _t('جلسة', 'sessions');
  String get totalMinutes => _t('دقيقة تركيز', 'focus minutes');
  String get bestDay => _t('أحسن يوم', 'Best day');
  String get noSessionsMonth => _t('الشهر لسه فاضي. أول جلسة النهارده تكفي.',
      'This month is still empty. One session today is enough.');
  String get dayDetails => _t('جلسات اليوم', 'Sessions that day');
  String get completed => _t('مكتملة', 'completed');
  String get partial => _t('جزئية', 'partial');
  String get stoppedByAdhan => _t('وقفت للأذان', 'paused for adhan');

  // الإعدادات
  String get settings => _t('الإعدادات', 'Settings');
  String get location => _t('الموقع', 'Location');
  String get useMyLocation => _t('استخدم موقعي', 'Use my location');
  String get useMyLocationBody => _t('بيجيب مدينتك من موقع الجهاز. لو مفيش إذن، اختارها بنفسك.',
      'Finds your city from the device location. If permission is off, pick it yourself.');
  String get locationDenied =>
      _t('مفيش إذن موقع. اختار المدينة بنفسك.', 'No location permission. Pick your city yourself.');
  String get locationUnavailable => _t('مش عارفين نجيب موقعك دلوقتي. اختار المدينة بنفسك.',
      "Couldn't read your location now. Pick your city yourself.");
  String get city => _t('المدينة', 'City');
  String get customLocation => _t('إحداثيات يدوية', 'Manual coordinates');
  String get latitude => _t('خط العرض', 'Latitude');
  String get longitude => _t('خط الطول', 'Longitude');
  String get save => _t('حفظ', 'Save');
  String get travelCancel => _t('إلغاء', 'Cancel');
  String get sessionsSettings => _t('الجلسات', 'Sessions');
  String get durationsLabel => _t('أطوال الجلسات', 'Session lengths');
  String get defaultDuration => _t('الطول الافتراضي', 'Default length');
  String get quietMode => _t('الهدوء', 'Quiet mode');
  String get quietModeBody => _t(
      'الهدوء بيقفل التطبيقات اللي بتشتتك خلال الجلسة. محتاج إذن «الوصول للاستخدام» من إعدادات أندرويد، والتطبيق بيوضح الغرض قبل ما تطلبه.',
      'Quiet mode blocks the apps that distract you during a session. It needs Android usage access; the app explains the purpose before asking.');
  String get quietModeGrant => _t('افتح الإعدادات', 'Open settings');
  String get prayerNotifications =>
      _t('إشعار وقت الصلاة', 'Prayer notifications');
  String get prayerNotificationsBody => _t(
      'تنبيه واحد عند دخول الوقت، حتى لو التطبيق مقفول',
      'One alert when the time enters, even if the app is closed');
  String get notificationsGranted => _t('الإشعارات مسموحة', 'Notifications allowed');
  String get notificationsDenied => _t('الإشعارات ممنوعة', 'Notifications blocked');
  String get notificationsUnsupported =>
      _t('الإشعارات مش متاحة هنا', 'Notifications are not available here');
  String get notificationsAllow => _t('اسمح بالإشعارات', 'Allow notifications');
  String get prayerAt => _t('وقت', 'Time for');
  String get travelMode => _t('وضع السفر', 'Travel mode');
  String get travelModeBody =>
      _t('اختار مدينة، والمواقيت تمشي عليها مؤقتًا', 'Pick a city and follow its times for a while');
  String get travelEnd => _t('إنهاء السفر', 'End travel');
  String get travelEndAsk =>
      _t('ترجع لمدينتك الأساسية؟', 'Go back to your home city?');
  String get untilDate => _t('لحد', 'until');
  String get cancel => _t('إلغاء', 'Cancel');
  String get thisWeek => _t('الأسبوع ده', 'This week');
  String get bestTime => _t('أحسن وقت عندك:', 'Your best time:');
  String get weekEmpty => _t('لسه مفيش جلسات الأسبوع ده', 'No sessions this week yet');
  String get weekFlat => _t('أسبوع هادي، جلسة واحدة بتفرق', 'A quiet week. One session makes a difference');
  String get hoursShort => _t('ساعة', 'h');
  String get backup => _t('نسخة احتياطية', 'Backup');
  String get backupBody => _t(
      'بياناتك محفوظة على الموبايل بس. احفظ نسخة قبل ما تغيّر الجهاز.',
      'Your data lives on this phone only. Save a copy before you switch.');
  String get backupSave => _t('احفظ نسخة على الجهاز', 'Save a copy on this phone');
  String get backupCopy => _t('انسخ البيانات', 'Copy the data');
  String get backupCopied => _t('اتنسخت', 'Copied');
  String get backupSaved => _t('اتحفظت في', 'Saved to');
  String get backupUnavailable =>
      _t('الحفظ على الجهاز مش متاح هنا. استخدم النسخ.', 'Saving to the phone is not available here. Use copy.');
  String get backupRestore => _t('استرجاع', 'Restore');
  String get backupRestoreHint => _t('الصق نص النسخة هنا', 'Paste the backup text here');
  String get backupRestored => _t('اتسترجع', 'Restored');
  String get backupRestoreConfirm => _t(
      'الاسترجاع هيستبدل إعداداتك وجلساتك ومهامك باللي في النسخة. تكمل؟',
      'Restoring replaces your settings, sessions and tasks with the backup. Continue?');
  String get backupRestoreYes => _t('أيوه، استرجع', 'Yes, restore');
  String get backupRestoreNo => _t('لأ، سيبه', 'No, keep mine');
  String get backupInvalid => _t('النص ده مش نسخة وتيرة صالحة', 'That is not a valid Wateera backup');
  String get adhanWarning => _t('تنبيه قبل الأذان', 'Before-adhan alert');
  String get adhanWarningBody => _t(
      '١٠ دقايق قبل الوقت، عشان الجلسة تقف بهدوء مش تتقطع',
      '10 minutes before, so the session wraps up instead of breaking');
  String get blockedAppsTitle => _t('التطبيقات الممنوعة', 'Blocked apps');
  String get blockedAppsBody => _t(
      'اللي بيتقفل وقت الهدوء. اختار اللي بيشدّك بس، مش كل حاجة.',
      'What quiet mode closes. Pick only what pulls you away.');
  String get blockedAppsSearch => _t('دوّر على تطبيق', 'Search apps');
  String get blockedAppsSave => _t('احفظ التغييرات', 'Save changes');
  String get blockedAppsSaved => _t('اتحفظ الاختيار', 'Saved');
  String get blockedAppsEmpty => _t('مفيش تطبيقات ظاهرة', 'No apps to show');
  String get blockedAppsNoDevice => _t(
      'مش عارفين نقرا تطبيقات الجهاز دلوقتي. جرّب تاني.',
      "Couldn't read the device apps right now. Try again.");
  String get blockedAppsRetry => _t('حاول تاني', 'Retry');
  String get blockedAppsChoose => _t('اختار التطبيقات', 'Choose apps');
  String get blockedAppsChooseHint =>
      _t('اختار اللي بيشدّك وقت الهدوء', 'Pick what pulls you during quiet');
  String get blockedAppsNone => _t('مفيش تطبيقات مختارة', 'No apps picked');
  String get prayerLock => _t('وقفة بعد الأذان', 'Pause after adhan');
  String get prayerLockBody => _t('من 5 لـ 10 دقايق، وفي زر طارئ دايمًا موجود.',
      'Five to ten minutes, with an emergency button always available.');
  String get language => _t('اللغة', 'Language');
  String get arabicLabel => _t('العربي', 'Arabic');
  String get englishLabel => _t('الإنجليزي', 'English');
  String get digits => _t('الأرقام', 'Numerals');
  String get westernDigits => _t('123', '123');
  String get easternDigits => _t('١٢٣', '١٢٣');
  String get about => _t('عن التطبيق', 'About');
  String get aboutBody => _t(
      'وتيرة تطبيق يوم واحد: مواقيت، ومهام قليلة، وجلسات تركيز. مفيش إعلانات، ومفيش بيع بيانات، ومفيش إشعارات بتشدّك.',
      'Wateera is one screen for the day: prayer times, a few tasks, and focus sessions. No ads, no data selling, no notifications pulling at you.');
  String get privacy => _t('الخصوصية', 'Privacy');
  String get privacyBody => _t(
      'كل بياناتك على جهازك. مفيش حساب، ومفيش سيرفر، ومفيش تتبّع.',
      'All your data stays on your device. No account, no server, no tracking.');
  String get version => _t('الإصدار', 'Version');

  // وتيرة+
  String get plus => _t('وتيرة+', 'Wateera+');
  String get plusTitle => _t('وتيرة+ بتشيل الحدود. مفيش إعلانات، وال مرة.', 'Wateera+ removes the limits. No ads, ever.');
  String get plusBody => _t(
      'الإصدار المجاني بيفضل مفيد فعليًا: مواقيت دقيقة، وشاشة اليوم، وجلسة واحدة في اليوم. وتيرة+ بتفتح الباقي.',
      'The free version stays genuinely useful: accurate times, the day screen, and one session a day. Wateera+ opens the rest.');
  String get plusFeatureSessions => _t('جلسات بلا حد في اليوم', 'Unlimited sessions a day');
  String get plusFeatureHistory => _t('سجل كامل لكل الشهور', 'The full month-by-month log');
  String get plusFeatureQuiet => _t('الهدوء على كل التطبيقات', 'Quiet mode for every app');
  String get plusFeatureTasks => _t('مهام لكل فترة من اليوم', 'Tasks for every stretch of the day');
  String get plusOnce => _t('مرة واحدة', 'one time');
  String get plusMonthly => _t('شهريًا', 'per month');
  String get plusYearly => _t('سنويًا', 'per year');
  String get plusEgyptPlan => _t('مصر — دفعة واحدة', 'Egypt — one payment');
  String get plusGulfPlan => _t('الخليج — شهري', 'Gulf — monthly');
  String get plusGulfYearly => _t('الخليج — سنوي', 'Gulf — yearly');
  String get plusWorldPlan => _t('باقي العالم — شهري', 'Rest of the world — monthly');
  String get plusCta => _t('فعّل وتيرة+', 'Get Wateera+');
  String get plusRestore => _t('استرجاع الشراء', 'Restore purchase');
  String get plusStub => _t(
      'الدفع مش متوصل في النسخة دي. الشاشة جاهزة، والشراء نفسه بيتوصل بمتجر جوجل بلاي قبل النشر.',
      'Payment is not connected in this build. The screen is ready; the purchase itself is wired to Google Play before release.');
  String get freePlan => _t('المجاني', 'Free');

  // عام
  String get close => _t('إغلاق', 'Close');
  String get done => _t('تم', 'Done');
  String get retry => _t('حاول تاني', 'Try again');
  String get todayWord => _t('النهارده', 'today');
  String get tomorrowWord => _t('بكرة', 'tomorrow');
}

class StringsScope extends InheritedWidget {
  const StringsScope({super.key, required this.strings, required super.child});

  final AppStrings strings;

  static AppStrings of(BuildContext context) {
    final StringsScope? scope =
        context.dependOnInheritedWidgetOfExactType<StringsScope>();
    assert(scope != null, 'StringsScope is missing above this widget');
    return scope!.strings;
  }

  @override
  bool updateShouldNotify(StringsScope oldWidget) =>
      oldWidget.strings.arabic != strings.arabic;
}
