import 'package:flutter/material.dart';

/// Kadenz design tokens. Single source of truth for colours and type; keep the
/// splash and icon colours in `pubspec.yaml` in step with [ink].
///
/// The app is always dark. The four answer colours are the exception: a verdict
/// fills the screen with its own ground so that it reads from a few metres.
class KadenzBrand {
  KadenzBrand._();

  /// Ground of the logo, the splash screens and every screen of the app.
  static const Color ink = Color(0xFF1C1C1C);
  static const Color logoGround = ink;

  /// Text on [ink], and the ground of primary buttons and "no verdict".
  static const Color paper = Color(0xFFF4F2EC);

  /// The bronze of the repeat sign: links, the active field, the torch.
  static const Color bronze = Color(0xFFC8A56F);

  /// Text that says something went wrong, on the dark ground.
  static const Color problem = Color(0xFFFFB4AB);

  static const Color onPaper = Color(0xFF1B1B1B);

  /// Secondary text on [ink].
  static const Color soft = Color(0xFFD6D2C8);

  /// Labels and third-level text on [ink].
  static const Color muted = Color(0xFFBAB6AB);

  static const Color card = Color(0xFF262524);
  static const Color cardBorder = Color(0xFF8C867A);

  // Answers. Each pair has a contrast well above 4.5:1.
  static const Color yesGround = Color(0xFF9BD67F);
  static const Color yesText = Color(0xFF10240A);
  static const Color alreadyGround = Color(0xFFF2B52B);
  static const Color alreadyText = Color(0xFF271A03);
  static const Color noGround = Color(0xFF7D1522);
  static const Color noText = Color(0xFFFFF7F0);
  static const Color openGround = paper;
  static const Color openText = onPaper;

  /// Scrim over the live camera. Dense enough for [paper] text to keep 4.5:1
  /// even when the camera looks at a lit phone screen.
  static const Color cameraScrim = Color(0xC70C0B0A);
  static const Color cameraScrimLight = Color(0xA80C0B0A);
  static const Color cameraBar = Color(0xDB0C0B0A);

  static const String displayFamily = 'Antonio';
  static const String textFamily = 'Inter';

  // Latin and Latin Extended are separate font files; a guest's name may need
  // both.
  static const List<String> _displayFallback = ['AntonioExt'];
  static const List<String> _textFallback = ['InterExt'];

  // Letter spacing is pinned to zero: Material would add its own, and widths
  // measured to fit a word would no longer hold.

  /// Antonio, for the large words.
  static TextStyle display(double size, {Color? color, double height = 1.2}) =>
      TextStyle(
        fontFamily: displayFamily,
        fontFamilyFallback: _displayFallback,
        fontWeight: FontWeight.w700,
        fontSize: size,
        letterSpacing: 0,
        height: height,
        color: color,
      );

  /// Inter, for everything that is read rather than glanced at.
  static TextStyle text(
    double size, {
    FontWeight weight = FontWeight.w400,
    Color? color,
    double height = 1.35,
  }) => TextStyle(
    fontFamily: textFamily,
    fontFamilyFallback: _textFallback,
    fontWeight: weight,
    fontSize: size,
    letterSpacing: 0,
    height: height,
    color: color,
  );

  static ThemeData theme() {
    const scheme = ColorScheme.dark(
      primary: bronze,
      onPrimary: ink,
      secondary: paper,
      onSecondary: ink,
      surface: ink,
      onSurface: paper,
      outline: muted,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: ink,
      fontFamily: textFamily,
      fontFamilyFallback: _textFallback,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      textSelectionTheme: const TextSelectionThemeData(cursorColor: bronze),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: bronze),
    );
  }
}
