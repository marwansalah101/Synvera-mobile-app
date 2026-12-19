import 'package:material_ui/material_ui.dart';

/// Synvera's design tokens, matching the web app.
abstract final class AppColors {
  static const navy = Color(0xFF0F2D5A);
  static const navyHover = Color(0xFF0B2447);
  static const navyLift = Color(0xFF16407A);
  static const navyTint = Color(0xFFE8EDF3);
  static const accent = Color(0xFF1565D8);
  static const accentTint = Color(0xFFEEF5FA);
  static const ink = Color(0xFF212529);
  static const title = Color(0xFF17324D);
  static const muted = Color(0xFF5F6B7A);
  static const border = Color(0xFFE3E8ED);
  static const background = Color(0xFFF6F8FA);
  static const surface = Color(0xFFFFFFFF);
  static const success = Color(0xFF2F855A);
  static const successTint = Color(0xFFEEF7F1);
  static const warning = Color(0xFFB45309);
  static const warningTint = Color(0xFFFFFBEB);

  /// Allergies, errors and destructive actions only.
  static const danger = Color(0xFF94443F);
  static const dangerTint = Color(0xFFFAF0EF);
  static const info = Color(0xFF2563EB);
  static const infoTint = Color(0xFFEFF6FF);
}

abstract final class Gap {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
}

abstract final class Radii {
  static const sm = Radius.circular(6);
  static const md = Radius.circular(10);
  static const lg = Radius.circular(14);
  static const xl = Radius.circular(20);
  static const pill = Radius.circular(999);
}

abstract final class Shadows {
  static const card = [
    BoxShadow(color: Color(0x0A0F2D5A), blurRadius: 10, offset: Offset(0, 2)),
  ];
  static const raised = [
    BoxShadow(color: Color(0x1F0F2D5A), blurRadius: 24, offset: Offset(0, 8)),
  ];
}

/// The smallest comfortable touch target.
const minTouch = 44.0;

const _fontFamily = 'DMSans';
const _fontFallback = ['NotoSansArabic'];

/// Figures that line up in columns: money, counts and times.
const tabular = [FontFeature.tabularFigures()];

ThemeData buildTheme({required bool arabic}) {
  // Arabic letters carry marks above and below the line and need more room.
  final tight = arabic ? 1.55 : 1.25;
  final body = arabic ? 1.65 : 1.45;

  TextStyle style(double size, FontWeight weight, double height, [Color color = AppColors.ink]) =>
      TextStyle(
        fontFamily: _fontFamily,
        fontFamilyFallback: _fontFallback,
        fontSize: size,
        fontWeight: weight,
        height: height,
        color: color,
        letterSpacing: 0,
        leadingDistribution: TextLeadingDistribution.even,
      );

  final text = TextTheme(
    displaySmall: style(28, FontWeight.w700, tight, AppColors.title),
    headlineSmall: style(22, FontWeight.w700, tight, AppColors.title),
    titleLarge: style(18, FontWeight.w700, tight, AppColors.title),
    titleMedium: style(16, FontWeight.w600, tight),
    titleSmall: style(14, FontWeight.w600, tight),
    bodyLarge: style(16, FontWeight.w400, body),
    bodyMedium: style(14, FontWeight.w400, body),
    bodySmall: style(13, FontWeight.w400, body, AppColors.muted),
    labelLarge: style(15, FontWeight.w600, tight),
    labelMedium: style(12, FontWeight.w500, tight, AppColors.muted),
    labelSmall: style(11, FontWeight.w600, tight, AppColors.muted),
  );

  const scheme = ColorScheme.light(
    primary: AppColors.navy,
    onPrimary: Colors.white,
    primaryContainer: AppColors.navyTint,
    onPrimaryContainer: AppColors.navy,
    secondary: AppColors.accent,
    error: AppColors.danger,
    errorContainer: AppColors.dangerTint,
    surface: AppColors.surface,
    onSurface: AppColors.ink,
    onSurfaceVariant: AppColors.muted,
    outline: AppColors.border,
    outlineVariant: AppColors.border,
    surfaceTint: Colors.transparent,
  );

  OutlineInputBorder field(Color color, [double width = 1]) => OutlineInputBorder(
        borderRadius: const BorderRadius.all(Radii.md),
        borderSide: BorderSide(color: color, width: width),
      );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: _fontFamily,
    fontFamilyFallback: _fontFallback,
    textTheme: text,
    scaffoldBackgroundColor: AppColors.background,
    dividerTheme: const DividerThemeData(color: AppColors.border, thickness: 1, space: 1),
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.surface,
      foregroundColor: AppColors.title,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: text.titleLarge,
      shape: const Border(bottom: BorderSide(color: AppColors.border)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      hintStyle: text.bodyMedium!.copyWith(color: AppColors.muted),
      errorMaxLines: 3,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: field(AppColors.border),
      enabledBorder: field(AppColors.border),
      focusedBorder: field(AppColors.accent, 1.5),
      errorBorder: field(AppColors.danger),
      focusedErrorBorder: field(AppColors.danger, 1.5),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.title,
      contentTextStyle: text.bodyMedium!.copyWith(color: Colors.white),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radii.md)),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radii.xl)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: text.titleLarge,
      contentTextStyle: text.bodyMedium,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radii.lg)),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: AppColors.navy),
    switchTheme: SwitchThemeData(
      thumbColor: const WidgetStatePropertyAll(Colors.white),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? AppColors.navy : const Color(0xFFCBD3DC),
      ),
    ),
  );
}

extension ThemeContext on BuildContext {
  TextTheme get text => Theme.of(this).textTheme;
}

extension TextStyleTweaks on TextStyle {
  TextStyle get tab => copyWith(fontFeatures: tabular);
  TextStyle get white => copyWith(color: Colors.white);
  TextStyle tint(Color color) => copyWith(color: color);
  TextStyle get medium => copyWith(fontWeight: FontWeight.w500);
  TextStyle get semibold => copyWith(fontWeight: FontWeight.w600);
  TextStyle get bold => copyWith(fontWeight: FontWeight.w700);
}
