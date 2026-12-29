import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

// ---------------------------------------------------------------------------
// CityLens AI — Approved Light & Dark Mode Palette Tokens
// Tokens marked "ours" differ from the original palette: they were changed after
// a review of the screens (SF-10); the original value is next to each one.
// theme.dart is the ONLY file with hard-coded colors: screens and widgets
// read colors from Theme.of(context) and context.appColors.
// ---------------------------------------------------------------------------

// Light Mode Tokens
const Color _lightCanvas = Color(0xFFFFF2F3);
const Color _lightCard = Color(0xFFFFFDFC); // ours, was FAF3F3
const Color _lightBorder = Color(0xFFDCC3C8); // ours, was E8DCDF
const Color _lightInk = Color(0xFF133533);
const Color _lightMuted = Color(0xFF4A5D5C);
const Color _lightCalmTint = Color(0xFFDDF0EE);
const Color _lightUrgentBadge = Color(0xFFFBEAE2);
const Color _lightUrgentText = Color(0xFF6E3219);

// Dark Mode Tokens
const Color _darkCanvas = Color(0xFF133533);
const Color _darkCard = Color(0xFF0C2625); // ours, was 261C24
const Color _darkBorder = Color(0xFF2F5C58); // ours, was 3B2B37
// The dark top bars (ours: they went from the plum card to plum).
const Color _darkBarStart = Color(0xFF0A2120);
const Color _darkBarEnd = Color(0xFF0D2A28);
const Color _darkInk = Color(0xFFFFF2F3);
const Color _darkMuted = Color(0xFFCFC2C5);
const Color _darkCalmTint = Color(0xFF1F4A47);
const Color _darkUrgentBadge = Color(0xFF4B2B1E);
const Color _darkUrgentText = Color(0xFFFFD7C2);

// Shared Accents
const Color _calmAccent = Color(0xFF8AB5B2);
const Color _urgentAccent = Color(0xFFD67D53);
const Color _subtleAccent = Color(0xFF3D212E);

/// Text on terracotta (ours). The normal ink reaches only 4.37:1 there.
const Color _onUrgentAccent = Color(0xFF102D2B);
const Color _errorLight = Color(0xFFB91C1C);
const Color _errorDark = Color(0xFFFCA5A5);

/// The ring and the shadow that lift a marker off the map, in both modes.
const Color mapMarkerRing = Color(0xFFFFFFFF);
const Color mapMarkerShadow = Color(0x55000000);

/// The four colors of the Google logo. They are the brand's, so they are the
/// same in both modes.
const Color googleBlue = Color(0xFF4285F4);
const Color googleGreen = Color(0xFF34A853);
const Color googleYellow = Color(0xFFFBBC05);
const Color googleRed = Color(0xFFEA4335);

/// Turns the light OpenStreetMap tiles into a calm dark green map.
///
/// Each row makes one output channel (red, green, blue, alpha) from the input
/// red, green, blue, alpha and a constant. The brightness is turned around,
/// but from a dark green (about #234845, the land) to a soft white (names),
/// not from black to white, and about half of the color of water, parks and
/// main roads stays.
const ColorFilter darkMapFilter = ColorFilter.matrix([
  0.1153, -1.1261, -0.1137, 0, 303.7, //
  -0.2971, -0.5495, -0.1009, 0, 299.4, //
  -0.2996, -1.0077, 0.3483, 0, 298.1, //
  0, 0, 0, 1, 0, //
]);

/// Extra, app-specific colors that [ColorScheme] has no slot for
/// (canvas/surface tokens, calm/urgent accents, severity, status, gradients).
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.canvas,
    required this.surfaceCard,
    required this.primaryInk,
    required this.mutedText,
    required this.calmAccent,
    required this.calmTint,
    required this.onCalmTint,
    required this.urgentAccent,
    required this.urgentBadge,
    required this.onUrgentBadge,
    required this.subtleAccent,
    required this.onSubtleAccent,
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

  // New semantic design-system tokens
  final Color canvas;
  final Color surfaceCard;
  final Color primaryInk;
  final Color mutedText;
  final Color calmAccent;
  final Color calmTint;
  final Color onCalmTint;
  final Color urgentAccent;
  final Color urgentBadge;
  final Color onUrgentBadge;
  final Color subtleAccent;
  final Color onSubtleAccent;

  /// Soft brand gradient, from top-start to bottom-end (RTL/LTR aware).
  final LinearGradient brandGradient;

  /// Dark brand color (drive mode background / headers) and text on it.
  final Color navy;
  final Color onNavy;
  final Color onNavyMuted;

  /// Attention color (urgent, AI, capture button) and readable text on it.
  final Color amber;
  final Color onAmber;

  /// Soft calm accent for small details.
  final Color cyan;

  /// "Approve" green (WCAG AA compliant).
  final Color success;
  final Color onSuccess;

  /// Small "active" dot in drive mode.
  final Color activeDot;

  final Color cardBorder;

  /// Soft calm background for placeholders, and text/icons on it.
  final Color tealTint;
  final Color onTealTint;

  /// "AI suggestion" badge.
  final Color aiBadge;
  final Color onAiBadge;

  /// Severity 1..5 (index 0..4) and the readable text color on each.
  final List<Color> severity;
  final List<Color> onSeverity;

  /// Status chip colors (soft background, strong text, accent dot/border).
  final StatusColors statusReceived;
  final StatusColors statusPlanned;
  final StatusColors statusFixed;

  /// Background color for [level] 1..5 (values outside are clamped).
  Color severityColor(int level) => severity[level.clamp(1, 5) - 1];

  /// Text/icon color on [severityColor].
  Color onSeverityColor(int level) => onSeverity[level.clamp(1, 5) - 1];

  @override
  AppColors copyWith({
    Color? canvas,
    Color? surfaceCard,
    Color? primaryInk,
    Color? mutedText,
    Color? calmAccent,
    Color? calmTint,
    Color? onCalmTint,
    Color? urgentAccent,
    Color? urgentBadge,
    Color? onUrgentBadge,
    Color? subtleAccent,
    Color? onSubtleAccent,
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
    canvas: canvas ?? this.canvas,
    surfaceCard: surfaceCard ?? this.surfaceCard,
    primaryInk: primaryInk ?? this.primaryInk,
    mutedText: mutedText ?? this.mutedText,
    calmAccent: calmAccent ?? this.calmAccent,
    calmTint: calmTint ?? this.calmTint,
    onCalmTint: onCalmTint ?? this.onCalmTint,
    urgentAccent: urgentAccent ?? this.urgentAccent,
    urgentBadge: urgentBadge ?? this.urgentBadge,
    onUrgentBadge: onUrgentBadge ?? this.onUrgentBadge,
    subtleAccent: subtleAccent ?? this.subtleAccent,
    onSubtleAccent: onSubtleAccent ?? this.onSubtleAccent,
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

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      canvas: Color.lerp(canvas, other.canvas, t) ?? canvas,
      surfaceCard: Color.lerp(surfaceCard, other.surfaceCard, t) ?? surfaceCard,
      primaryInk: Color.lerp(primaryInk, other.primaryInk, t) ?? primaryInk,
      mutedText: Color.lerp(mutedText, other.mutedText, t) ?? mutedText,
      calmAccent: Color.lerp(calmAccent, other.calmAccent, t) ?? calmAccent,
      calmTint: Color.lerp(calmTint, other.calmTint, t) ?? calmTint,
      onCalmTint: Color.lerp(onCalmTint, other.onCalmTint, t) ?? onCalmTint,
      urgentAccent:
          Color.lerp(urgentAccent, other.urgentAccent, t) ?? urgentAccent,
      urgentBadge: Color.lerp(urgentBadge, other.urgentBadge, t) ?? urgentBadge,
      onUrgentBadge:
          Color.lerp(onUrgentBadge, other.onUrgentBadge, t) ?? onUrgentBadge,
      subtleAccent:
          Color.lerp(subtleAccent, other.subtleAccent, t) ?? subtleAccent,
      onSubtleAccent:
          Color.lerp(onSubtleAccent, other.onSubtleAccent, t) ?? onSubtleAccent,
      brandGradient:
          LinearGradient.lerp(brandGradient, other.brandGradient, t) ??
          brandGradient,
      navy: Color.lerp(navy, other.navy, t) ?? navy,
      onNavy: Color.lerp(onNavy, other.onNavy, t) ?? onNavy,
      onNavyMuted: Color.lerp(onNavyMuted, other.onNavyMuted, t) ?? onNavyMuted,
      amber: Color.lerp(amber, other.amber, t) ?? amber,
      onAmber: Color.lerp(onAmber, other.onAmber, t) ?? onAmber,
      cyan: Color.lerp(cyan, other.cyan, t) ?? cyan,
      success: Color.lerp(success, other.success, t) ?? success,
      onSuccess: Color.lerp(onSuccess, other.onSuccess, t) ?? onSuccess,
      activeDot: Color.lerp(activeDot, other.activeDot, t) ?? activeDot,
      cardBorder: Color.lerp(cardBorder, other.cardBorder, t) ?? cardBorder,
      tealTint: Color.lerp(tealTint, other.tealTint, t) ?? tealTint,
      onTealTint: Color.lerp(onTealTint, other.onTealTint, t) ?? onTealTint,
      aiBadge: Color.lerp(aiBadge, other.aiBadge, t) ?? aiBadge,
      onAiBadge: Color.lerp(onAiBadge, other.onAiBadge, t) ?? onAiBadge,
      severity: t >= 0.5 ? other.severity : severity,
      onSeverity: t >= 0.5 ? other.onSeverity : onSeverity,
      statusReceived: StatusColors.lerp(
        statusReceived,
        other.statusReceived,
        t,
      ),
      statusPlanned: StatusColors.lerp(statusPlanned, other.statusPlanned, t),
      statusFixed: StatusColors.lerp(statusFixed, other.statusFixed, t),
    );
  }
}

/// Colors of one status chip.
@immutable
class StatusColors {
  const StatusColors({
    required this.background,
    required this.foreground,
    required this.accent,
  });

  final Color background; // soft tint
  final Color foreground; // text (>= 4.5:1 on background)
  final Color accent; // dot and border

  static StatusColors lerp(StatusColors a, StatusColors b, double t) =>
      StatusColors(
        background: Color.lerp(a.background, b.background, t) ?? a.background,
        foreground: Color.lerp(a.foreground, b.foreground, t) ?? a.foreground,
        accent: Color.lerp(a.accent, b.accent, t) ?? a.accent,
      );
}

const AppColors _lightAppColors = AppColors(
  canvas: _lightCanvas,
  surfaceCard: _lightCard,
  primaryInk: _lightInk,
  mutedText: _lightMuted,
  calmAccent: _calmAccent,
  calmTint: _lightCalmTint,
  onCalmTint: _lightInk,
  urgentAccent: _urgentAccent,
  urgentBadge: _lightUrgentBadge,
  onUrgentBadge: _lightUrgentText,
  subtleAccent: _subtleAccent,
  onSubtleAccent: _darkInk,
  brandGradient: LinearGradient(
    begin: AlignmentDirectional.topStart,
    end: AlignmentDirectional.bottomEnd,
    colors: [_lightInk, _subtleAccent],
  ),
  navy: _lightInk,
  onNavy: _darkInk,
  onNavyMuted: _darkMuted,
  amber: _urgentAccent,
  onAmber: _onUrgentAccent,
  cyan: _calmAccent,
  success: Color(0xFF166534),
  onSuccess: _darkInk,
  activeDot: Color(0xFF22C55E),
  cardBorder: _lightBorder,
  tealTint: _lightCalmTint,
  onTealTint: _lightInk,
  aiBadge: _lightUrgentBadge,
  onAiBadge: _lightUrgentText,
  severity: [
    Color(0xFF8AB5B2), // 1 - calm
    Color(0xFFA3C9A8), // 2 - mild
    Color(0xFFE9C46A), // 3 - moderate
    Color(0xFFD67D53), // 4 - urgent
    Color(0xFFB91C1C), // 5 - critical
  ],
  onSeverity: [_lightInk, _lightInk, _lightInk, _onUrgentAccent, _darkInk],
  statusReceived: StatusColors(
    background: _lightCalmTint,
    foreground: _lightInk,
    accent: _calmAccent,
  ),
  statusPlanned: StatusColors(
    background: _lightUrgentBadge,
    foreground: _lightUrgentText,
    accent: _urgentAccent,
  ),
  statusFixed: StatusColors(
    background: Color(0xFFE7F5EC),
    foreground: Color(0xFF166534),
    accent: Color(0xFF15803D),
  ),
);

const AppColors _darkAppColors = AppColors(
  canvas: _darkCanvas,
  surfaceCard: _darkCard,
  primaryInk: _darkInk,
  mutedText: _darkMuted,
  calmAccent: _calmAccent,
  calmTint: _darkCalmTint,
  onCalmTint: _darkInk,
  urgentAccent: _urgentAccent,
  urgentBadge: _darkUrgentBadge,
  onUrgentBadge: _darkUrgentText,
  subtleAccent: _subtleAccent,
  onSubtleAccent: _darkInk,
  brandGradient: LinearGradient(
    begin: AlignmentDirectional.topStart,
    end: AlignmentDirectional.bottomEnd,
    colors: [_darkBarStart, _darkBarEnd],
  ),
  navy: _darkBarStart,
  onNavy: _darkInk,
  onNavyMuted: _darkMuted,
  amber: _urgentAccent,
  onAmber: _onUrgentAccent,
  cyan: _calmAccent,
  success: Color(0xFF8AB5B2),
  onSuccess: _lightInk,
  activeDot: Color(0xFF4ADE80),
  cardBorder: _darkBorder,
  tealTint: _darkCalmTint,
  onTealTint: _darkInk,
  aiBadge: _darkUrgentBadge,
  onAiBadge: _darkUrgentText,
  severity: [
    Color(0xFF8AB5B2), // 1 - calm
    Color(0xFFA3C9A8), // 2 - mild
    Color(0xFFE9C46A), // 3 - moderate
    Color(0xFFD67D53), // 4 - urgent
    Color(0xFFD62424), // 5 - critical (ours, was DC2626)
  ],
  onSeverity: [_lightInk, _lightInk, _lightInk, _onUrgentAccent, _darkInk],
  statusReceived: StatusColors(
    background: _darkCalmTint,
    foreground: _darkInk,
    accent: _calmAccent,
  ),
  statusPlanned: StatusColors(
    background: _darkUrgentBadge,
    foreground: _darkUrgentText,
    accent: _urgentAccent,
  ),
  statusFixed: StatusColors(
    background: Color(0xFF1B3B2B),
    foreground: Color(0xFFBBF7D0),
    accent: Color(0xFF4ADE80),
  ),
);

/// Short way to read [AppColors]: `context.appColors.canvas`.
extension AppColorsContext on BuildContext {
  AppColors get appColors => Theme.of(this).extension<AppColors>()!;
}

/// Default Light Mode theme of the app (kept as `buildAppTheme` for
/// compatibility with existing callers).
ThemeData buildAppTheme() => buildLightTheme();

/// Light Mode [ThemeData] using the CityLens AI soft blush & deep-teal palette.
ThemeData buildLightTheme() => _buildTheme(
  brightness: Brightness.light,
  colors: _lightAppColors,
  primary: _lightInk,
  onPrimary: _darkInk,
  error: _errorLight,
  onError: _darkInk,
);

/// Dark Mode [ThemeData] using the CityLens AI deep-teal palette.
ThemeData buildDarkTheme() => _buildTheme(
  brightness: Brightness.dark,
  colors: _darkAppColors,
  primary: _calmAccent,
  onPrimary: _lightInk,
  error: _errorDark,
  onError: _lightInk,
);

ThemeData _buildTheme({
  required Brightness brightness,
  required AppColors colors,
  required Color primary,
  required Color onPrimary,
  required Color error,
  required Color onError,
}) {
  final isDark = brightness == Brightness.dark;
  final colorScheme = ColorScheme(
    brightness: brightness,
    primary: primary,
    onPrimary: onPrimary,
    primaryContainer: colors.calmTint,
    onPrimaryContainer: colors.onCalmTint,
    secondary: colors.urgentAccent,
    onSecondary: _onUrgentAccent,
    secondaryContainer: isDark ? colors.subtleAccent : colors.urgentBadge,
    onSecondaryContainer: isDark ? colors.primaryInk : colors.onUrgentBadge,
    tertiary: colors.calmAccent,
    onTertiary: _lightInk,
    surface: colors.surfaceCard,
    onSurface: colors.primaryInk,
    onSurfaceVariant: colors.mutedText,
    outline: colors.mutedText,
    outlineVariant: colors.cardBorder,
    error: error,
    onError: onError,
  );

  final base = ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: colorScheme,
  );
  final text = base.textTheme.apply(
    bodyColor: colors.primaryInk,
    displayColor: colors.primaryInk,
  );

  // Dark mode has no visible shadows: a soft border marks the edge of what
  // floats above the screen (dialogs, sheets, menus, messages).
  final edge = isDark ? BorderSide(color: colors.cardBorder) : BorderSide.none;

  // Touch targets >= 48 px; soft 14 px rounded pill-friendly buttons.
  const buttonSize = Size.fromHeight(52);
  final buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(14),
  );
  final inputBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: BorderSide(color: colors.cardBorder),
  );

  return base.copyWith(
    scaffoldBackgroundColor: colors.canvas,
    extensions: [colors],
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
      bodySmall: text.bodySmall?.copyWith(
        fontSize: 15,
        color: colors.mutedText,
      ),
      labelLarge: text.labelLarge?.copyWith(fontSize: 16),
      labelMedium: text.labelMedium?.copyWith(fontSize: 15),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: isDark ? colors.surfaceCard : _lightInk,
      foregroundColor: _darkInk,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      iconTheme: const IconThemeData(color: _darkInk),
      actionsIconTheme: const IconThemeData(color: _darkInk),
      titleTextStyle: text.titleLarge?.copyWith(
        color: _darkInk,
        fontWeight: FontWeight.w700,
      ),
      systemOverlayStyle: SystemUiOverlayStyle.light,
    ),
    cardTheme: CardThemeData(
      color: colors.surfaceCard,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: colors.cardBorder),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: colors.surfaceCard,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        side: edge,
      ),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: primary,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        minimumSize: buttonSize,
        backgroundColor: primary,
        foregroundColor: onPrimary,
        elevation: 0,
        shape: buttonShape,
        textStyle: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: buttonSize,
        backgroundColor: primary,
        foregroundColor: onPrimary,
        elevation: 0,
        shape: buttonShape,
        textStyle: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: buttonSize,
        foregroundColor: colors.primaryInk,
        side: BorderSide(color: colors.cardBorder, width: 1.5),
        shape: buttonShape,
        textStyle: text.titleMedium,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        foregroundColor: primary,
        textStyle: text.bodyLarge,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: colors.surfaceCard,
      border: inputBorder,
      enabledBorder: inputBorder,
      focusedBorder: inputBorder.copyWith(
        borderSide: BorderSide(color: primary, width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: colors.surfaceCard,
      selectedColor: colors.calmTint,
      side: BorderSide(color: colors.cardBorder),
      shape: const StadiumBorder(),
      labelStyle: text.labelLarge?.copyWith(color: colors.primaryInk),
      iconTheme: IconThemeData(color: primary),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: isDark ? colors.surfaceCard : _lightInk,
      contentTextStyle: text.bodyLarge?.copyWith(color: _darkInk),
      actionTextColor: colors.calmAccent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: edge,
      ),
    ),
    drawerTheme: DrawerThemeData(
      backgroundColor: colors.surfaceCard,
      surfaceTintColor: Colors.transparent,
    ),
    dividerTheme: DividerThemeData(color: colors.cardBorder),
    dialogTheme: DialogThemeData(
      backgroundColor: colors.surfaceCard,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: edge,
      ),
      titleTextStyle: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      contentTextStyle: text.bodyLarge,
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: colors.surfaceCard,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: edge,
      ),
      textStyle: text.bodyLarge,
    ),
  );
}
