/// تطبيق مثبّت على الجهاز، جاي من الطبقة الأصلية.
///
/// مفيش قائمة ثابتة هنا عن قصد: التطبيقات اللي بتتقفل هي اللي المستخدم شافها
/// على جهازه واختارها. أي لستة متخيّلة معناها إن التطبيق بيدّعي أسماء مش موجودة.
class InstalledApp {
  const InstalledApp({required this.packageName, required this.label});

  final String packageName;
  final String label;
}
