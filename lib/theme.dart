import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

// Brand palette. theme.dart is the ONLY file with hard-coded colors:
// screens and widgets read colors from Theme.of(context).
const Color _teal = Color(0xFF0E7490); // primary (Civic Teal)
const Color _navy = Color(0xFF0B2E4F); // dark / gradient end (Deep Navy)
const Color _amber = Color(0xFFF59E0B); // accent: attention, urgent, AI
const Color _cyan = Color(0xFF22D3EE); // small details only
const Color _background = Color(0xFFF4F7FA); // scaffold background
const Color _white = Color(0xFFFFFFFF); // cards and surfaces
const Color _error = Color(0xFFDC2626);
const Color _border = Color(0xFFE2E8F0); // 1px card / input border
const Color _ink = Color(0xFF0F172A); // main text
const Color _inkMuted = Color(0xFF475569); // secondary text (7:1 on white)

/// Extra, app-specific colors that ColorScheme has no slot for
/// (severity, status, brand gradient...).
///
/// A ThemeExtension is Flutter's official way to add our own fields to
/// ThemeData. It is still part of the ONE app theme: widgets read it with
/// `Theme.of(context).extension<AppColors>()!` (or the shorter
/// `context.appColors` below), and it changes together with the theme.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.brandGradient,
    required this.navy,
    required this.onNavy,
    required this.onNavyMuted,
    required this.amber,
    required this.onAmber,
    required this.cyan,
    required this.success,
    required this.onSuccess,
    required this.activeDot,
    required this.cardBorder,
    required this.tealTint,
    required this.onTealTint,
    required this.aiBadge,
    required this.onAiBadge,
    required this.severity,
    required this.onSeverity,
    required this.statusReceived,
    required this.statusPlanned,
    required this.statusFixed,
  });

  /// Teal -> navy, from the top-start corner to the bottom-end corner
  /// (AlignmentDirectional follows RTL / LTR).
  final LinearGradient brandGradient;

  /// Dark brand color (drive mode background) and text on it.
  final Color navy;
  final Color onNavy;
  final Color onNavyMuted;

  /// Attention color (urgent, AI, capture button) and readable text on it.
  final Color amber;
  final Color onAmber;

  /// Light cyan accent, for small details only.
  final Color cyan;

  /// "Approve" green (dark enough for white text, WCAG AA).
  final Color success;
  final Color onSuccess;

  /// Small "active" dot in drive mode.
  final Color activeDot;

  final Color cardBorder;

  /// Soft teal background for placeholders, and text/icons on it.
  final Color tealTint;
  final Color onTealTint;

  /// "AI suggestion" badge.
  final Color aiBadge;
  final Color onAiBadge;

  /// Severity 1..5 (index 0..4) and the readable text color on each.
  final List<Color> severity;
  final List<Color> onSeverity;

  /// Status chip colors (light background, strong text, accent dot/border).
  final StatusColors statusReceived;
  final StatusColors statusPlanned;
  final StatusColors statusFixed;

  /// Background color for [level] 1..5 (values outside are clamped).
  Color severityColor(int level) => severity[level.clamp(1, 5) - 1];

  /// Text/icon color on [severityColor].
  Color onSeverityColor(int level) => onSeverity[level.clamp(1, 5) - 1];

  @override
  AppColors copyWith({
    LinearGradient? brandGradient,
    Color? navy,
    Color? onNavy,
    Color? onNavyMuted,
    Color? amber,
    Color? onAmber,
    Color? cyan,
    Color? success,
    Color? onSuccess,
    Color? activeDot,
    Color? cardBorder,
    Color? tealTint,
    Color? onTealTint,
    Color? aiBadge,
    Color? onAiBadge,
    List<Color>? severity,
    List<Color>? onSeverity,
    StatusColors? statusReceived,
    StatusColors? statusPlanned,
    StatusColors? statusFixed,
  }) => AppColors(
    brandGradient: brandGradient ?? this.brandGradient,
    navy: navy ?? this.navy,
    onNavy: onNavy ?? this.onNavy,
    onNavyMuted: onNavyMuted ?? this.onNavyMuted,
    amber: amber ?? this.amber,
    onAmber: onAmber ?? this.onAmber,
    cyan: cyan ?? this.cyan,
    success: success ?? this.success,
    onSuccess: onSuccess ?? this.onSuccess,
    activeDot: activeDot ?? this.activeDot,
    cardBorder: cardBorder ?? this.cardBorder,
    tealTint: tealTint ?? this.tealTint,
    onTealTint: onTealTint ?? this.onTealTint,
    aiBadge: aiBadge ?? this.aiBadge,
    onAiBadge: onAiBadge ?? this.onAiBadge,
    severity: severity ?? this.severity,
    onSeverity: onSeverity ?? this.onSeverity,
    statusReceived: statusReceived ?? this.statusReceived,
    statusPlanned: statusPlanned ?? this.statusPlanned,
    statusFixed: statusFixed ?? this.statusFixed,
  );

  /// Used by animated theme changes. We have one fixed theme (no dark mode),
  /// so switching at the half-way point is enough.
  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) =>
      other is AppColors && t >= 0.5 ? other : this;
}

/// Colors of one status chip.
@immutable
class StatusColors {
  const StatusColors({
    required this.background,
    required this.foreground,
    required this.accent,
  });

  final Color background; // light tint
  final Color foreground; // text (>= 4.5:1 on background)
  final Color accent; // dot and border (the brand status color)
}

const AppColors _appColors = AppColors(
  brandGradient: LinearGradient(
    begin: AlignmentDirectional.topStart,
    end: AlignmentDirectional.bottomEnd,
    colors: [_teal, _navy],
  ),
  navy: _navy,
  onNavy: _white,
  onNavyMuted: Color(0xFFB6C0CA),
  amber: _amber,
  onAmber: _navy, // white on amber is only 2.1:1
  cyan: _cyan,
  success: Color(0xFF15803D), // #16A34A is too light for white text
  onSuccess: _white,
  activeDot: Color(0xFF22C55E),
  cardBorder: _border,
  tealTint: Color(0xFFE0F2F5),
  onTealTint: Color(0xFF155E75),
  aiBadge: Color(0xFFFEF3C7),
  onAiBadge: Color(0xFF78350F),
  severity: [
    Color(0xFF22C55E), // 1
    Color(0xFF84CC16), // 2
    Color(0xFFF59E0B), // 3
    Color(0xFFF97316), // 4
    Color(0xFFDC2626), // 5
  ],
  // Navy text on the light colors, white only on red (all >= 4.5:1).
  onSeverity: [_navy, _navy, _navy, _navy, _white],
  statusReceived: StatusColors(
    background: Color(0xFFEFF6FF),
    foreground: Color(0xFF2563EB),
    accent: Color(0xFF2563EB),
  ),
  statusPlanned: StatusColors(
    background: Color(0xFFFFFBEB),
    foreground: Color(0xFF92400E), // darker than #D97706 for contrast
    accent: Color(0xFFD97706),
  ),
  statusFixed: StatusColors(
    background: Color(0xFFF0FDF4),
    foreground: Color(0xFF166534), // darker than #16A34A for contrast
    accent: Color(0xFF16A34A),
  ),
);

/// Short way to read [AppColors]: `context.appColors.navy`.
extension AppColorsContext on BuildContext {
  AppColors get appColors => Theme.of(this).extension<AppColors>()!;
}

/// The one theme of the app. Screens read it with Theme.of(context).
ThemeData buildAppTheme() {
  final colorScheme = ColorScheme.fromSeed(seedColor: _teal).copyWith(
    primary: _teal,
    onPrimary: _white,
    primaryContainer: _appColors.tealTint,
    onPrimaryContainer: _navy,
    secondary: _amber,
    onSecondary: _navy,
    secondaryContainer: _appColors.aiBadge,
    onSecondaryContainer: _appColors.onAiBadge,
    surface: _white,
    onSurface: _ink,
    onSurfaceVariant: _inkMuted,
    outline: _inkMuted,
    outlineVariant: _border,
    error: _error,
    onError: _white,
  );
  final base = ThemeData(colorScheme: colorScheme);
  final text = base.textTheme.apply(bodyColor: _ink, displayColor: _ink);

  // Minimum size for all buttons: full width, 52 px high (touch target >= 48).
  const buttonSize = Size.fromHeight(52);
  final buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(14),
  );
  final inputBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: const BorderSide(color: _border),
  );

  return base.copyWith(
    scaffoldBackgroundColor: _background,
    extensions: const [_appColors],
    // Clear hierarchy: titles bold, body regular. All text at least 16.
    textTheme: text.copyWith(
      headlineSmall: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
      titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      titleSmall: text.titleSmall?.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w700,
      ),
      bodyLarge: text.bodyLarge?.copyWith(fontSize: 18),
      bodyMedium: text.bodyMedium?.copyWith(fontSize: 16),
      bodySmall: text.bodySmall?.copyWith(fontSize: 16),
      labelLarge: text.labelLarge?.copyWith(fontSize: 16),
      labelMedium: text.labelMedium?.copyWith(fontSize: 16),
    ),
    // Plain AppBar fallback; GradientAppBar paints the gradient on top.
    appBarTheme: AppBarTheme(
      backgroundColor: _teal,
      foregroundColor: _white,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      iconTheme: const IconThemeData(color: _white),
      actionsIconTheme: const IconThemeData(color: _white),
      titleTextStyle: text.titleLarge?.copyWith(
        color: _white,
        fontWeight: FontWeight.w700,
      ),
      // Light status-bar icons on the dark gradient.
      systemOverlayStyle: SystemUiOverlayStyle.light,
    ),
    cardTheme: CardThemeData(
      color: _white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: _border),
      ),
    ),
    listTileTheme: const ListTileThemeData(
      iconColor: _teal,
      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        minimumSize: buttonSize,
        backgroundColor: _teal,
        foregroundColor: _white,
        elevation: 0,
        shape: buttonShape,
        textStyle: text.titleMedium?.copyWith(fontWeight: FontWeight.bold),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: buttonSize,
        foregroundColor: _teal,
        side: const BorderSide(color: _teal, width: 1.5),
        shape: buttonShape,
        textStyle: text.titleMedium,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        foregroundColor: _teal,
        textStyle: text.bodyLarge,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: _white,
      border: inputBorder,
      enabledBorder: inputBorder,
      focusedBorder: inputBorder.copyWith(
        borderSide: const BorderSide(color: _teal, width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: _white,
      side: const BorderSide(color: _border),
      shape: const StadiumBorder(),
      labelStyle: text.labelLarge?.copyWith(color: _ink),
      iconTheme: const IconThemeData(color: _teal),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: _navy,
      contentTextStyle: text.bodyLarge?.copyWith(color: _white),
      actionTextColor: _cyan,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    drawerTheme: const DrawerThemeData(
      backgroundColor: _white,
      surfaceTintColor: Colors.transparent,
    ),
    dividerTheme: const DividerThemeData(color: _border),
    dialogTheme: DialogThemeData(
      backgroundColor: _white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      titleTextStyle: text.titleLarge,
      contentTextStyle: text.bodyLarge,
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: _white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      textStyle: text.bodyLarge,
    ),
  );
}
