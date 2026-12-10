import 'package:flutter/material.dart';

/// هوية وتيرة الجديدة: موف على أسود، إضاءة، وحركة.
/// التباين كله متظبط على AA أو أعلى: النص الأساسي ١٨:١، الثانوي ٧:١، الموف على الخلفية ٩:١.
class Brand {
  const Brand._();

  // الخلفيات
  static const Color background = Color(0xFF07060B);
  static const Color surface = Color(0xFF120E1A);
  static const Color surfaceRaised = Color(0xFF1A1326);
  static const Color surfaceSoft = Color(0xFF231A33);

  // الموف
  static const Color accent = Color(0xFFC084FC);
  static const Color accentStrong = Color(0xFFA855F7);
  static const Color accentSoft = Color(0xFFF0ABFC);
  static const Color glow = Color(0xFF8B5CF6);
  static const Color accentTint = Color(0x24C084FC);

  // النصوص
  static const Color textPrimary = Color(0xFFF4F1FA);
  static const Color textMuted = Color(0xFFA79DBE);

  // الحدود
  static const Color border = Color(0x1FFFFFFF);

  /// أسماء قديمة، بتشاور على الألوان الجديدة عشان أي كود قديم يفضل شغال.
  @Deprecated('استخدم accent')
  static const Color deepGreen = accent;
  @Deprecated('استخدم background')
  static const Color warmWhite = background;
  @Deprecated('استخدم surfaceSoft')
  static const Color sand = surfaceSoft;
  @Deprecated('استخدم accentSoft')
  static const Color gold = accentSoft;
  @Deprecated('استخدم textPrimary')
  static const Color charcoal = textPrimary;
  @Deprecated('استخدم textMuted')
  static const Color muted = textMuted;
  @Deprecated('استخدم border')
  static const Color hairline = border;
  @Deprecated('استخدم accentTint')
  static const Color greenTint = accentTint;

  /// توهّج جاهز للكروت والأزرار.
  static List<BoxShadow> glowShadow({
    double blur = 26,
    double spread = 0,
    Color color = glow,
    double opacity = 0.38,
  }) =>
      <BoxShadow>[
        BoxShadow(
          color: color.withValues(alpha: opacity),
          blurRadius: blur,
          spreadRadius: spread,
        ),
      ];

  /// الحركة الأساسية.
  static const Duration motion = Duration(milliseconds: 260);
  static const Curve motionCurve = Curves.easeOutCubic;

  // الخطين المتحقق منهم بس. Almarai اتشال: بيطلع مربعات في بيئة البناء دي
  // وكان بيحمّل ٤٥٠ كيلو في الـAPK من غير ما يستخدم. الشكل الحديث جاي من
  // الأوزان والمقاسات والمسافات.
  static const String fontHeading = 'NotoKufiArabic';
  static const String fontBody = 'IBMPlexSansArabic';
  static const String fontNumbers = 'Inter';

  /// عناوين: Noto Kufi Arabic بوزن ثقيل، حروف متقاربة.
  static TextStyle heading({
    double size = 24,
    double weight = 700,
    Color color = textPrimary,
    double height = 1.34,
    double letterSpacing = -0.3,
  }) {
    return TextStyle(
      fontFamily: fontHeading,
      fontSize: size,
      height: height,
      letterSpacing: letterSpacing,
      color: color,
      fontWeight: _weight(weight),
      fontFamilyFallback: const <String>[fontBody],
    );
  }

  /// نصوص: IBM Plex Sans Arabic عادي.
  static TextStyle body({
    double size = 15,
    FontWeight weight = FontWeight.w400,
    Color color = textPrimary,
    double height = 1.6,
  }) {
    return TextStyle(
      fontFamily: fontBody,
      fontSize: size,
      fontWeight: weight,
      height: height,
      color: color,
      fontFamilyFallback: const <String>[fontHeading],
    );
  }

  /// أرقام وساعات: Inter، توهّج خفيف بيتظبط من اللي بيستخدمه.
  static TextStyle numbers({
    double size = 15,
    FontWeight weight = FontWeight.w600,
    Color color = textPrimary,
  }) {
    return TextStyle(
      fontFamily: fontNumbers,
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: 1.25,
      letterSpacing: 0.2,
      fontFamilyFallback: const <String>[fontBody],
    );
  }

  static FontWeight _weight(double value) {
    if (value >= 700) return FontWeight.w700;
    if (value >= 600) return FontWeight.w600;
    if (value >= 500) return FontWeight.w500;
    if (value >= 400) return FontWeight.w400;
    return FontWeight.w300;
  }
}

ThemeData buildWateeraTheme() {
  final ColorScheme scheme = const ColorScheme.dark(
    primary: Brand.accent,
    onPrimary: Brand.background,
    primaryContainer: Brand.surfaceRaised,
    onPrimaryContainer: Brand.accentSoft,
    secondary: Brand.accentSoft,
    onSecondary: Brand.background,
    surface: Brand.surface,
    onSurface: Brand.textPrimary,
    surfaceContainerHighest: Brand.surfaceSoft,
    outline: Brand.border,
    error: Color(0xFFFF8A9B),
    onError: Brand.background,
  );

  final TextTheme textTheme = TextTheme(
    displayLarge: Brand.heading(size: 40),
    displayMedium: Brand.heading(size: 32),
    headlineLarge: Brand.heading(size: 26),
    headlineMedium: Brand.heading(size: 22),
    titleLarge: Brand.heading(size: 19, weight: 600),
    titleMedium: Brand.body(size: 17, weight: FontWeight.w600),
    bodyLarge: Brand.body(size: 16),
    bodyMedium: Brand.body(size: 15),
    bodySmall: Brand.body(size: 13, color: Brand.textMuted),
    labelLarge: Brand.body(size: 15, weight: FontWeight.w600),
  );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: Brand.background,
    canvasColor: Brand.background,
    fontFamily: Brand.fontBody,
    textTheme: textTheme,
    splashFactory: InkSparkle.splashFactory,
    appBarTheme: AppBarTheme(
      backgroundColor: Brand.background,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: Brand.heading(size: 20, weight: 600),
      iconTheme: const IconThemeData(color: Brand.textPrimary),
    ),
    cardTheme: CardThemeData(
      color: Brand.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Brand.border),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: Brand.accent,
        foregroundColor: Brand.background,
        minimumSize: const Size.fromHeight(54),
        textStyle: Brand.body(size: 16, weight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: Brand.accent,
        textStyle: Brand.body(size: 15, weight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Brand.accent,
        minimumSize: const Size.fromHeight(52),
        side: const BorderSide(color: Brand.border),
        textStyle: Brand.body(size: 15, weight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Brand.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: Brand.accentTint,
      elevation: 0,
      height: 70,
      labelTextStyle: WidgetStateProperty.all(Brand.body(size: 12)),
      iconTheme: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
        final bool selected = states.contains(WidgetState.selected);
        return IconThemeData(color: selected ? Brand.accent : Brand.textMuted);
      }),
    ),
    dividerTheme: const DividerThemeData(color: Brand.border, thickness: 1),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: Brand.surfaceRaised,
      contentTextStyle: Brand.body(size: 14, color: Brand.textPrimary),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((Set<WidgetState> states) =>
          states.contains(WidgetState.selected) ? Brand.background : Brand.textMuted),
      trackColor: WidgetStateProperty.resolveWith((Set<WidgetState> states) =>
          states.contains(WidgetState.selected) ? Brand.accent : Brand.surfaceSoft),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Brand.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Brand.surface,
      surfaceTintColor: Colors.transparent,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Brand.surface,
      hintStyle: Brand.body(size: 14, color: Brand.textMuted),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Brand.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Brand.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Brand.accent),
      ),
    ),
  );
}

/// الخط الكبير بيحتاج مساحة أكبر: الأشرطة اللي بتتقسم بالتساوي بتقصّ النص.
bool isLargeText(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(1) > 1.3;
