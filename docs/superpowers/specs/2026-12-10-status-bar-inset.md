# شريط الحالة كان بيغطي أول سطر في شاشة التطبيقات

**البلاغ:** على جهاز المستخدم، شاشة التطبيقات (اختيار التطبيقات المشتتة) بتفتح والنص
التعريفي تحت شريط الحالة، وأول سطر مخفي ورا الساعة والأيقونات.

**السبب (اتأكد من الكود، مش تخمين):** `HomeShell` بيحط التابات جوه `IndexedStack`
من غير أي `SafeArea`، و`BlockedAppsScreen` في وضع التاب بيلفّ نفسه في `SafeArea(top: false)`.
النتيجة: التاب بيبدأ من y=0 والشريط بيغطي أول ~٤٤ نقطة. التابات التانية
(النهارده، الإحصائيات، الإعدادات) كان عندها `SafeArea` خاص بيها فمظهرتش المشكلة.

## الإصلاح (على مستوى واحد، مش padding سحري في شاشة)

`HomeShell` بقى بيلفّ `IndexedStack` في `SafeArea(bottom: false)`، فكل التابات بتاخد
الحافة العلوية مرة واحدة، والشاشات اللي جواها `SafeArea` بقت بتشوف padding صفر فمفيش
حشو مزدوج. وشلت `top: false` من `BlockedAppsScreen` عشان يبقى صح لو انفتحت كراوت
منفصل كمان.

الشاشات المدفوعة (routed) كلها فيها `AppBar` أو `SafeArea` علوي، فمفيش حالة تانية
اتأثرت — اتراجعوا واحد واحد: `backup_screen`, `prayer_settings_screen`, `prayer_times_screen`,
`session_screen`, `onboarding_screen`, `settings_screen`, `log_screen`, `today_screen`.

`SafeArea` بيقرا `MediaQuery.viewPadding`، فبيشتغل مع notch، punch-hole، وشريط حالة مخفي.

## الاختبارات

`test/top_inset_test.dart` — بيضبط `viewPadding` علوي ٤٤ نقطة منطقية وبيتأكد إن
أول نص في شاشة التطبيقات عند y ≥ ٤٤ (كان ٤ قبل الإصلاح)، وإن شاشة النهارده كذلك.
ولقطة `21_apps_status_bar` في `tool/screens_test.dart` لنفس الحالة.
