/// التطبيقات اللي الهدوء بيقفلها افتراضيًا.
///
/// ليه قائمة ثابتة؟ عشان مانطلبش إذن QUERY_ALL_PACKAGES اللي جوجل بترفضه
/// على تطبيقات مش محتاجة عرض كل التطبيقات. شاشة اختيار التطبيقات جاية بعد كده.
class BlockedApp {
  const BlockedApp(this.packageName, this.labelAr, this.labelEn);

  final String packageName;
  final String labelAr;
  final String labelEn;
}

const List<BlockedApp> kBlockedApps = <BlockedApp>[
  BlockedApp('com.instagram.android', 'إنستجرام', 'Instagram'),
  BlockedApp('com.zhiliaoapp.musically', 'تيك توك', 'TikTok'),
  BlockedApp('com.facebook.katana', 'فيسبوك', 'Facebook'),
  BlockedApp('com.twitter.android', 'إكس', 'X'),
  BlockedApp('com.snapchat.android', 'سناب شات', 'Snapchat'),
  BlockedApp('com.google.android.youtube', 'يوتيوب', 'YouTube'),
  BlockedApp('com.netflix.mediaclient', 'نتفليكس', 'Netflix'),
  BlockedApp('com.reddit.frontpage', 'ريديت', 'Reddit'),
];

List<String> get defaultBlockedPackages =>
    kBlockedApps.map((BlockedApp app) => app.packageName).toList(growable: false);

/// تطبيق مثبّت على الجهاز، جاي من الطبقة الأصلية.
class InstalledApp {
  const InstalledApp({required this.packageName, required this.label});

  final String packageName;
  final String label;
}

/// نفس القائمة الثابتة بشكل [InstalledApp]، للاستخدام لما الطبقة الأصلية
/// مش متاحة (ويب أو تست) أو مالقيناش تطبيقات.
List<InstalledApp> fallbackInstalledApps(bool arabic) => kBlockedApps
    .map((BlockedApp app) => InstalledApp(
          packageName: app.packageName,
          label: arabic ? app.labelAr : app.labelEn,
        ))
    .toList(growable: false);
