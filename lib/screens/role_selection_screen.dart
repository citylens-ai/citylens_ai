import 'package:material_ui/material_ui.dart';

import '../models/user_role.dart';
import '../theme.dart';
import '../widgets/app_logo.dart';
import '../widgets/language_menu_button.dart';

/// Page 0 (S-0) — Role Selection / Welcome Screen (`/role-select`).
///
/// Clean, minimal entry screen:
/// - Upper-left (RTL end) soft pill LanguageMenuButton
/// - Large centered hero AppLogo (132 dp) + CityLens AI title + 2-line tagline
/// - Three soft 20 px role cards (Citizen, Worker, Manager) with >= 52 px height
/// - Clean single-line footer prompt
class RoleSelectionScreen extends StatefulWidget {
  const RoleSelectionScreen({
    super.key,
    this.onRoleSelected,
    this.initialHighlightedRole,
    this.currentLanguageCode,
    this.onLanguageSelected,
    this.onThemeModeToggle,
  });

  /// Called when the user selects Citizen, Worker, or Manager.
  /// TODO(integration): connect role selection to S-1 Login flow and AuthGate.
  final ValueChanged<UserRole>? onRoleSelected;

  /// Optional initial highlighted role for UI Sandbox state inspection.
  final UserRole? initialHighlightedRole;

  /// Optional language override for standalone UI Sandbox previews.
  final String? currentLanguageCode;
  final ValueChanged<String>? onLanguageSelected;

  /// Called when the user taps the Light / Dark mode toggle button.
  // TODO(integration): connect theme mode toggle to persistent app settings / user preference
  final VoidCallback? onThemeModeToggle;

  @override
  State<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends State<RoleSelectionScreen> {
  UserRole? _selectedRole;

  @override
  void initState() {
    super.initState();
    _selectedRole = widget.initialHighlightedRole;
  }

  @override
  void didUpdateWidget(covariant RoleSelectionScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialHighlightedRole != oldWidget.initialHighlightedRole) {
      _selectedRole = widget.initialHighlightedRole;
    }
  }

  void _handleSelect(UserRole role) {
    setState(() => _selectedRole = role);
    widget.onRoleSelected?.call(role);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final lang =
        widget.currentLanguageCode ??
        Localizations.localeOf(context).languageCode;
    final copy = _RoleSelectionCopy.forLanguage(lang);

    return Scaffold(
      backgroundColor: colors.canvas,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight:
                    (constraints.maxHeight - 40).clamp(0, double.infinity),
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                height: 42,
                                decoration: ShapeDecoration(
                                  color: colors.surfaceCard,
                                  shape: StadiumBorder(
                                    side: BorderSide(color: colors.cardBorder),
                                  ),
                                ),
                                child: LanguageMenuButton(
                                  currentCode: widget.currentLanguageCode,
                                  onLanguageSelected: widget.onLanguageSelected,
                                ),
                              ),
                              _ThemeToggleButton(
                                isDark: isDark,
                                onPressed: widget.onThemeModeToggle,
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          const Center(child: AppLogo(size: 132)),
                          const SizedBox(height: 16),
                          Text(
                            'CityLens AI',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: colors.primaryInk,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            copy.subtitleLine1,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              color: colors.primaryInk,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            copy.subtitleLine2,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14,
                              color: colors.mutedText,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 28),
                          _RoleCard(
                            badge: _RoleIconBadge(
                              primaryIcon: Icons.person_outline_rounded,
                              accentIcon: Icons.photo_camera_outlined,
                              isSelected: _selectedRole == UserRole.resident,
                            ),
                            title: copy.citizenTitle,
                            subtitle: copy.citizenSubtitle,
                            isSelected: _selectedRole == UserRole.resident,
                            onTap: () => _handleSelect(UserRole.resident),
                          ),
                          const SizedBox(height: 12),
                          _RoleCard(
                            badge: _RoleIconBadge(
                              primaryIcon: Icons.engineering_outlined,
                              accentIcon: Icons.build_outlined,
                              isSelected: _selectedRole == UserRole.crew,
                            ),
                            title: copy.workerTitle,
                            subtitle: copy.workerSubtitle,
                            isSelected: _selectedRole == UserRole.crew,
                            onTap: () => _handleSelect(UserRole.crew),
                          ),
                          const SizedBox(height: 12),
                          _RoleCard(
                            badge: _RoleIconBadge(
                              primaryIcon: Icons.bar_chart_rounded,
                              accentIcon: Icons.dashboard_outlined,
                              isSelected: _selectedRole == UserRole.manager,
                            ),
                            title: copy.managerTitle,
                            subtitle: copy.managerSubtitle,
                            isSelected: _selectedRole == UserRole.manager,
                            onTap: () => _handleSelect(UserRole.manager),
                          ),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.only(top: 28, bottom: 8),
                        child: Text(
                          copy.footerPrompt,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: colors.mutedText,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ThemeToggleButton extends StatelessWidget {
  const _ThemeToggleButton({
    required this.isDark,
    required this.onPressed,
  });

  final bool isDark;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Semantics(
      button: true,
      label: isDark ? 'Switch to Light Mode' : 'Switch to Dark Mode',
      child: Material(
        color: colors.surfaceCard,
        shape: CircleBorder(side: BorderSide(color: colors.cardBorder)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 42,
            height: 42,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              transitionBuilder: (child, animation) => RotationTransition(
                turns: Tween<double>(begin: 0.85, end: 1.0).animate(animation),
                child: FadeTransition(opacity: animation, child: child),
              ),
              child: Icon(
                isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                key: ValueKey(isDark),
                size: 20,
                color: colors.primaryInk,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RoleIconBadge extends StatelessWidget {
  const _RoleIconBadge({
    required this.primaryIcon,
    required this.accentIcon,
    required this.isSelected,
  });

  final IconData primaryIcon;
  final IconData accentIcon;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return SizedBox(
      width: 50,
      height: 50,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: isSelected
                  ? colors.calmAccent.withValues(alpha: 0.28)
                  : colors.calmTint,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              primaryIcon,
              size: 25,
              color: colors.onCalmTint,
            ),
          ),
          PositionedDirectional(
            bottom: -2,
            end: -2,
            child: Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: colors.surfaceCard,
                shape: BoxShape.circle,
                border: Border.all(color: colors.cardBorder),
              ),
              child: Icon(
                accentIcon,
                size: 11,
                color: colors.primaryInk,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoleCard extends StatefulWidget {
  const _RoleCard({
    required this.badge,
    required this.title,
    required this.subtitle,
    required this.isSelected,
    required this.onTap,
  });

  final Widget badge;
  final String title;
  final String subtitle;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  State<_RoleCard> createState() => _RoleCardState();
}

class _RoleCardState extends State<_RoleCard> {
  bool _isHovered = false;
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final active = widget.isSelected || _isHovered;

    final borderColor = widget.isSelected
        ? colors.calmAccent
        : _isHovered
        ? colors.calmAccent.withValues(alpha: 0.75)
        : colors.cardBorder;

    final cardColor = widget.isSelected
        ? colors.calmTint.withValues(alpha: 0.45)
        : colors.surfaceCard;

    return Semantics(
      button: true,
      selected: widget.isSelected,
      label: '${widget.title} - ${widget.subtitle}',
      child: MouseRegion(
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        child: AnimatedScale(
          scale: _isPressed ? 0.985 : 1.0,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOutCubic,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: borderColor,
                width: active ? 1.5 : 1,
              ),
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(20),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: widget.onTap,
                onTapDown: (_) => setState(() => _isPressed = true),
                onTapUp: (_) => setState(() => _isPressed = false),
                onTapCancel: () => setState(() => _isPressed = false),
                borderRadius: BorderRadius.circular(20),
                highlightColor: colors.calmTint.withValues(alpha: 0.5),
                splashColor: colors.calmAccent.withValues(alpha: 0.2),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 52),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 16,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        widget.badge,
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.title,
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: colors.primaryInk,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                widget.subtitle,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: colors.mutedText,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RoleSelectionCopy {
  const _RoleSelectionCopy({
    required this.subtitleLine1,
    required this.subtitleLine2,
    required this.citizenTitle,
    required this.citizenSubtitle,
    required this.workerTitle,
    required this.workerSubtitle,
    required this.managerTitle,
    required this.managerSubtitle,
    required this.footerPrompt,
  });

  final String subtitleLine1;
  final String subtitleLine2;
  final String citizenTitle;
  final String citizenSubtitle;
  final String workerTitle;
  final String workerSubtitle;
  final String managerTitle;
  final String managerSubtitle;
  final String footerPrompt;

  static _RoleSelectionCopy forLanguage(String code) => switch (code) {
    'ar' => const _RoleSelectionCopy(
      subtitleLine1: 'نظام ذكي لإدارة وصيانة البلدة',
      subtitleLine2: 'نصل السكان والطواقم والمديرين',
      citizenTitle: 'مواطن / مواطنة',
      citizenSubtitle: 'بلاغ سريع عن الأعطال ومتابعة الحالة',
      workerTitle: 'عامل / عاملة صيانة',
      workerSubtitle: 'جدول العمل اليومي، الملاحة وإغلاق المهام ميدانياً',
      managerTitle: 'مدير / مديرة',
      managerSubtitle: 'غرفة العمليات، المؤشرات، وتحديد الأولويات',
      footerPrompt: 'اختر دورك للمتابعة',
    ),
    'en' => const _RoleSelectionCopy(
      subtitleLine1: 'Smart system for managing and maintaining the town',
      subtitleLine2: 'Connecting residents, crew, and managers',
      citizenTitle: 'Citizen / Resident',
      citizenSubtitle: 'Quick hazard reporting and status tracking',
      workerTitle: 'Worker / Maintenance Crew',
      workerSubtitle: 'Daily work route, navigation, and field task closure',
      managerTitle: 'Manager',
      managerSubtitle: 'Control room, metrics, and setting priorities',
      footerPrompt: 'Choose your role to continue',
    ),
    _ => const _RoleSelectionCopy(
      subtitleLine1: 'מערכת חכמה לניהול ותחזוקת היישוב',
      subtitleLine2: 'מחברים תושבים, צוות ומנהלים',
      citizenTitle: 'תושב / תושבת',
      citizenSubtitle: 'דיווח מהיר על מפגעים ומעקב אחר סטטוס',
      workerTitle: 'עובד / עובדת תחזוקה',
      workerSubtitle: 'סידור עבודה יומי, ניווט וסגירת משימות בשטח',
      managerTitle: 'מנהל / מנהלת',
      managerSubtitle: 'חדר בקרה, מדדים, וקביעת סדרי עדיפויות',
      footerPrompt: 'בחרו את התפקיד שלכם כדי להמשיך',
    ),
  };
}
