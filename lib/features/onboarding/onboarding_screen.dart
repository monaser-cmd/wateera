import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/brand.dart';
import '../../core/l10n.dart';
import '../../data/models.dart';
import '../../state/app_state.dart';
import '../../widgets/brand_logo.dart';
import '../../widgets/common.dart';
import '../settings/pickers.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _next() {
    if (_page == 3) {
      context.read<AppState>().patchSettings((AppSettings s) => s.copyWith(onboardingDone: true));
      return;
    }
    _controller.nextPage(duration: Brand.motion, curve: Brand.motionCurve);
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = StringsScope.of(context);
    final AppState app = context.watch<AppState>();

    return Scaffold(
      backgroundColor: Brand.background,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: () => context
                    .read<AppState>()
                    .patchSettings((AppSettings value) => value.copyWith(onboardingDone: true)),
                child: Text(s.skip, style: Brand.body(size: 14, color: Brand.textMuted)),
              ),
            ),
            Expanded(
              child: PageView(
                controller: _controller,
                onPageChanged: (int index) => setState(() => _page = index),
                children: <Widget>[
                  _WelcomePage(strings: s),
                  _CityPage(strings: s, app: app),
                  _MethodPage(strings: s, app: app),
                  _NotificationPage(strings: s, app: app),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: Column(
                children: <Widget>[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      for (int i = 0; i < 4; i++)
                        AnimatedContainer(
                          duration: Brand.motion,
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: i == _page ? 22 : 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: i == _page ? Brand.accent : Brand.surfaceSoft,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: _next,
                    child: Text(_page == 3 ? s.onboardingStart : s.next),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WelcomePage extends StatelessWidget {
  const _WelcomePage({required this.strings});

  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const BrandMark(size: 104),
          const SizedBox(height: 28),
          Text(strings.appName, style: Brand.heading(size: 34)),
          const SizedBox(height: 6),
          Text(strings.tagline, style: Brand.heading(size: 17, weight: 400, color: Brand.accentSoft)),
          const SizedBox(height: 20),
          Text(strings.onboardingWelcome, style: Brand.body(size: 17, weight: FontWeight.w500)),
          const SizedBox(height: 12),
          Text(strings.onboardingWelcomeBody, style: Brand.body(size: 14.5, color: Brand.textMuted)),
        ],
      ),
    );
  }
}

class _CityPage extends StatelessWidget {
  const _CityPage({required this.strings, required this.app});

  final AppStrings strings;
  final AppState app;

  @override
  Widget build(BuildContext context) {
    final City city = app.city;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(strings.onboardingCityTitle, style: Brand.heading(size: 26)),
          const SizedBox(height: 8),
          Text(strings.onboardingCityBody, style: Brand.body(size: 14.5, color: Brand.textMuted)),
          const SizedBox(height: 24),
          WateeraCard(
            onTap: () async {
              final City? picked = await showCityPicker(context, current: city);
              if (picked == null || !context.mounted) return;
              await context.read<AppState>().patchSettings((AppSettings s) => s.copyWith(
                    cityId: picked.id,
                    method: picked.defaultMethod,
                    useCustomLocation: false,
                  ));
            },
            child: Row(
              children: <Widget>[
                const Icon(Icons.place_outlined, color: Brand.accent),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(city.name(strings), style: Brand.body(size: 17, weight: FontWeight.w600)),
                      const SizedBox(height: 3),
                      Text(city.country(strings), style: Brand.body(size: 13, color: Brand.textMuted)),
                    ],
                  ),
                ),
                Text(strings.city, style: Brand.body(size: 12.5, color: Brand.accent)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MethodPage extends StatelessWidget {
  const _MethodPage({required this.strings, required this.app});

  final AppStrings strings;
  final AppState app;

  @override
  Widget build(BuildContext context) {
    final CalcMethod method = app.settings.method;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(strings.onboardingMethodTitle, style: Brand.heading(size: 26)),
          const SizedBox(height: 8),
          Text(strings.onboardingMethodBody, style: Brand.body(size: 14.5, color: Brand.textMuted)),
          const SizedBox(height: 24),
          WateeraCard(
            onTap: () async {
              final CalcMethod? picked = await showMethodPicker(context, current: method);
              if (picked == null || !context.mounted) return;
              await context
                  .read<AppState>()
                  .patchSettings((AppSettings s) => s.copyWith(method: picked));
            },
            child: Row(
              children: <Widget>[
                const Icon(Icons.explore_outlined, color: Brand.accent),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(method.label(strings), style: Brand.body(size: 15, weight: FontWeight.w600)),
                      const SizedBox(height: 3),
                      Text(method.angles(strings), style: Brand.body(size: 12.5, color: Brand.textMuted)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// آخر خطوة: إذن الإشعارات. من غير إذن التطبيق بيفضل شغّال، بس المستخدم مش
/// هيعرف إن الصلاة دخلت وهو مش فاتح الشاشة.
class _NotificationPage extends StatefulWidget {
  const _NotificationPage({required this.strings, required this.app});

  final AppStrings strings;
  final AppState app;

  @override
  State<_NotificationPage> createState() => _NotificationPageState();
}

class _NotificationPageState extends State<_NotificationPage> {
  bool? _granted;
  bool _busy = false;

  Future<void> _ask() async {
    setState(() => _busy = true);
    final AppState app = context.read<AppState>();
    final bool granted = await app.requestNotificationPermission();
    if (!mounted) return;
    if (granted) {
      // الإذن لوحده مش إشعارات: بنفعّل إشعارات الصلاة كمان، وإلا المستخدم
      // بيدّي إذن وبيستنى إشعار مش جاي.
      await app.patchSettings(
          (AppSettings current) => current.copyWith(prayerNotifications: true));
      await app.syncPrayerNotifications();
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _granted = granted;
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = widget.strings;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(s.onboardingNotifTitle, style: Brand.heading(size: 24)),
          const SizedBox(height: 10),
          Text(s.onboardingNotifBody, style: Brand.body(size: 14, color: Brand.textMuted)),
          const SizedBox(height: 20),
          if (_granted == null)
            FilledButton.tonal(
              onPressed: _busy ? null : _ask,
              child: Text(s.onboardingNotifEnable, style: Brand.body(size: 15)),
            )
          else
            Text(
              _granted! ? s.onboardingNotifGranted : s.onboardingNotifDenied,
              style: Brand.body(
                size: 13.5,
                color: _granted! ? Brand.accentSoft : Brand.textMuted,
              ),
            ),
        ],
      ),
    );
  }
}
