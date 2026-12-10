import 'package:flutter/material.dart';

/// إيقاع الحركة في وتيرة.
///
/// كل حركة بتحترم إعداد «تقليل الحركة» في النظام: لو مفعّل، المدة بتبقى صفر
/// والتأثير بيثبت على حالته النهائية، فمفيش حاجة بتتحرك ومفيش حاجة بتختفي.
class Motion {
  const Motion._();

  static const Duration fast = Duration(milliseconds: 150);
  static const Duration base = Duration(milliseconds: 280);
  static const Duration slow = Duration(milliseconds: 460);
  static const Duration ambient = Duration(milliseconds: 2600);

  static const Curve enter = Curves.easeOutCubic;
  static const Curve emphasis = Curves.easeOutQuint;

  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  static Duration scale(BuildContext context, Duration duration) =>
      reduced(context) ? Duration.zero : duration;
}
