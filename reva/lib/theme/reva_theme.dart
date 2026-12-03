import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// REVA's visual identity, taken from the REVA website: a calm light page
/// (#F0F6FA) with navy headings, royal blue actions and a pale "snow" blue
/// highlight, set in Montserrat.
class RevaTheme {
  // Website palette.
  static const Color primary = Color(0xFF4169E1);
  static const Color snow = Color(0xFFB2E0F4);
  static const Color navy = Color(0xFF0A1E3F);
  static const Color heroMid = Color(0xFF1A3A7A);
  static const Color heroEnd = Color(0xFF1565C0);
  static const Color facebook = Color(0xFF1877F2);
  static const Color cyan = Color(0xFF00FFFF);

  // Names the rest of the app already uses.
  static const Color background = Color(0xFFF0F6FA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color accent = primary;
  static const Color textPrimary = navy;
  static const Color textSecondary = Color(0xFF5A6A80);

  /// Hairline border, the website's rgba(65,105,225,0.15).
  static const Color border = Color(0x264169E1);
  static const Color danger = Color(0xFFD32F2F);

  static const String fontFamily = 'Montserrat';

  static ThemeData get light {
    const scheme = ColorScheme.light(
      primary: primary,
      onPrimary: Colors.white,
      secondary: snow,
      onSecondary: navy,
      surface: surface,
      onSurface: navy,
      surfaceTint: Colors.transparent,
      error: danger,
    );

    final base = ThemeData(
      useMaterial3: true,
      fontFamily: fontFamily,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      appBarTheme: const AppBarTheme(
        backgroundColor: background,
        foregroundColor: navy,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          color: navy,
          fontSize: 16,
          fontWeight: FontWeight.w800,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: const Color(0x1F4169E1),
        elevation: 0,
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith<TextStyle?>((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: fontFamily,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.4,
            color: selected ? primary : textSecondary,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith<IconThemeData?>((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 24,
            color: selected ? primary : textSecondary,
          );
        }),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          minimumSize: const Size(64, 48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontWeight: FontWeight.w800,
            fontSize: 14,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primary,
          minimumSize: const Size(64, 48),
          side: const BorderSide(color: primary, width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
      ),
      dividerTheme: const DividerThemeData(color: border, space: 1, thickness: 1),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: primary),
    );

    return base.copyWith(
      textTheme: base.textTheme.apply(bodyColor: textPrimary, displayColor: textPrimary),
    );
  }

  /// Older name, kept so code that still says RevaTheme.dark keeps working.
  static ThemeData get dark => light;
}
