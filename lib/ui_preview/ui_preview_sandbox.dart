import 'package:material_ui/material_ui.dart';

import '../models/issue.dart';
import '../models/user_role.dart';
import '../screens/daily_route_screen.dart';
import '../screens/location_picker_overlay.dart';
import '../screens/login_screen.dart';
import '../screens/my_reports_screen.dart';
import '../screens/new_report_screen.dart';
import '../screens/role_selection_screen.dart';
import '../screens/sign_up_screen.dart';
import '../screens/task_details_screen.dart';
import '../theme.dart';
import '../widgets/ai_badge.dart';
import '../widgets/ai_corner_frame.dart';
import '../widgets/app_buttons.dart';
import '../widgets/app_logo.dart';
import '../widgets/map_card.dart';
import '../widgets/navigate_button.dart';
import '../widgets/priority_line.dart';
import '../widgets/severity_label.dart';
import '../widgets/soft_photo_frame.dart';
import '../widgets/status_chip.dart';
import 'preview_models.dart';

/// Viewport presets required by UI_DESIGN_RULES.md for overflow & RTL QA.
enum PreviewViewport { responsive, phone360x800, phone412x915 }

/// Standalone root widget for inspecting all CityLens AI UI tokens,
/// screens, locales (he/ar/en), text scaling (100%/130%), and Light/Dark modes
/// without touching backend logic, auth, or repositories.
class UiPreviewSandboxApp extends StatefulWidget {
  const UiPreviewSandboxApp({super.key});

  @override
  State<UiPreviewSandboxApp> createState() => _UiPreviewSandboxAppState();
}

class _UiPreviewSandboxAppState extends State<UiPreviewSandboxApp> {
  ThemeMode _themeMode = ThemeMode.light;
  Locale _locale = const Locale('he');
  double _textScale = 1.0;
  PreviewViewport _viewport = PreviewViewport.responsive;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CityLens AI — UI Sandbox',
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      theme: buildLightTheme(),
      darkTheme: buildDarkTheme(),
      themeAnimationDuration: const Duration(milliseconds: 280),
      themeAnimationCurve: Curves.easeOutCubic,
      locale: _locale,
      supportedLocales: const [Locale('he'), Locale('ar'), Locale('en')],
      localizationsDelegates: const [...GlobalMaterialLocalizations.delegates],
      home: UiPreviewSandboxScreen(
        themeMode: _themeMode,
        locale: _locale,
        textScale: _textScale,
        viewport: _viewport,
        onThemeModeChanged: (mode) => setState(() => _themeMode = mode),
        onLocaleChanged: (locale) => setState(() => _locale = locale),
        onTextScaleChanged: (scale) => setState(() => _textScale = scale),
        onViewportChanged: (vp) => setState(() => _viewport = vp),
      ),
    );
  }
}

/// Interactive UI Sandbox shell for Step 1–5 visual inspection.
class UiPreviewSandboxScreen extends StatefulWidget {
  const UiPreviewSandboxScreen({
    super.key,
    required this.themeMode,
    required this.locale,
    required this.textScale,
    required this.viewport,
    required this.onThemeModeChanged,
    required this.onLocaleChanged,
    required this.onTextScaleChanged,
    required this.onViewportChanged,
  });

  final ThemeMode themeMode;
  final Locale locale;
  final double textScale;
  final PreviewViewport viewport;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final ValueChanged<Locale> onLocaleChanged;
  final ValueChanged<double> onTextScaleChanged;
  final ValueChanged<PreviewViewport> onViewportChanged;

  @override
  State<UiPreviewSandboxScreen> createState() => _UiPreviewSandboxScreenState();
}

class _UiPreviewSandboxScreenState extends State<UiPreviewSandboxScreen> {
  PreviewPageSpec _selectedPage = previewPages[1]; // S-0 Role Selection
  int _selectedStateIndex = 0;
  UserRole _sandboxRole = UserRole.resident;

  void _openSandboxControls(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          final colors = sheetContext.appColors;
          final isDark = Theme.of(sheetContext).brightness == Brightness.dark;
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'UI Sandbox Controls',
                        style: Theme.of(sheetContext).textTheme.titleMedium,
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: isDark ? 'Light Mode' : 'Dark Mode',
                        onPressed: () {
                          widget.onThemeModeChanged(
                            isDark ? ThemeMode.light : ThemeMode.dark,
                          );
                          setSheetState(() {});
                        },
                        icon: Icon(isDark ? Icons.light_mode : Icons.dark_mode),
                      ),
                    ],
                  ),
                  Divider(color: colors.cardBorder),
                  const SizedBox(height: 8),
                  _SandboxControlBar(
                    selectedPage: _selectedPage,
                    selectedStateIndex: _selectedStateIndex,
                    textScale: widget.textScale,
                    viewport: widget.viewport,
                    onPageSelected: (page) {
                      setState(() {
                        _selectedPage = page;
                        _selectedStateIndex = 0;
                      });
                      setSheetState(() {});
                    },
                    onStateSelected: (idx) {
                      setState(() => _selectedStateIndex = idx);
                      setSheetState(() {});
                    },
                    onTextScaleChanged: (scale) {
                      widget.onTextScaleChanged(scale);
                      setSheetState(() {});
                    },
                    onViewportChanged: (vp) {
                      widget.onViewportChanged(vp);
                      setSheetState(() {});
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onLongPress: () => _openSandboxControls(context),
        child: _ViewportFrame(
          viewport: widget.viewport,
          textScale: widget.textScale,
          child: switch (_selectedPage.id) {
            PreviewPageId.tokenGallery => _TokenGalleryView(
              stateName: _selectedPage.states[_selectedStateIndex],
            ),
            PreviewPageId.s0RoleSelect => RoleSelectionScreen(
              initialHighlightedRole: _selectedStateIndex == 1
                  ? UserRole.resident
                  : null,
              currentLanguageCode: widget.locale.languageCode,
              onLanguageSelected: (code) =>
                  widget.onLocaleChanged(Locale(code)),
              onThemeModeToggle: () => widget.onThemeModeChanged(
                Theme.of(context).brightness == Brightness.dark
                    ? ThemeMode.light
                    : ThemeMode.dark,
              ),
              onRoleSelected: (role) {
                // TODO(integration): connect role selection to S-1 Login flow and AuthGate
                setState(() {
                  _sandboxRole = role;
                  _selectedPage = previewPages[2]; // S-1 Login
                  _selectedStateIndex = role == UserRole.resident ? 0 : 1;
                });
              },
            ),
            PreviewPageId.s1Login => LoginScreen(
              selectedRole: _selectedStateIndex == 1
                  ? (_sandboxRole == UserRole.resident
                        ? UserRole.crew
                        : _sandboxRole)
                  : _selectedStateIndex == 0
                  ? UserRole.resident
                  : _sandboxRole,
              useMockAuth: true,
              currentLanguageCode: widget.locale.languageCode,
              previewLoading: _selectedStateIndex == 2,
              previewWrongCredentials: _selectedStateIndex == 3,
              previewShowForgotPassword: _selectedStateIndex == 4,
              previewGoogleLoading: _selectedStateIndex == 5,
              previewGoogleError: _selectedStateIndex == 6,
              onBack: () => setState(() {
                _selectedPage = previewPages[1]; // Back to S-0
                _selectedStateIndex = 0;
              }),
              onSignUpTap: () {
                // TODO(integration): connect to S-11 Sign-Up preview/route
                setState(() {
                  _selectedPage = previewPages[3]; // S-11 Sign-Up
                  _selectedStateIndex = 0;
                });
              },
              onLoginSuccess: () {
                // TODO(integration): connect mock login success to real Firebase Auth / AuthGate routing
                setState(() {
                  _selectedPage = switch (_sandboxRole) {
                    UserRole.resident => previewPages[4], // S-6 New Report
                    UserRole.crew => previewPages[7], // S-2 Daily Route
                    UserRole.manager => previewPages[9], // S-8 Ops Room
                  };
                  _selectedStateIndex = 0;
                });
              },
              onThemeModeToggle: () => widget.onThemeModeChanged(
                Theme.of(context).brightness == Brightness.dark
                    ? ThemeMode.light
                    : ThemeMode.dark,
              ),
            ),
            PreviewPageId.s11SignUp => SignUpScreen(
              useMockAuth: true,
              currentLanguageCode: widget.locale.languageCode,
              previewValidationError: _selectedStateIndex == 1,
              previewLoading: _selectedStateIndex == 2,
              previewGoogleLoading: _selectedStateIndex == 3,
              previewGoogleError: _selectedStateIndex == 4,
              previewSuccess: _selectedStateIndex == 5,
              onBack: () => setState(() {
                _selectedPage = previewPages[2]; // Back to S-1 Citizen Login
                _selectedStateIndex = 0;
              }),
              onLoginTap: () => setState(() {
                _selectedPage = previewPages[2]; // Back to S-1 Citizen Login
                _selectedStateIndex = 0;
              }),
              onSignUpSuccess: () {
                // TODO(integration): connect to S-6 NewReportScreen
                setState(() {
                  _selectedPage = previewPages[4]; // S-6 New Report
                  _selectedStateIndex = 0;
                });
              },
              onThemeModeToggle: () => widget.onThemeModeChanged(
                Theme.of(context).brightness == Brightness.dark
                    ? ThemeMode.light
                    : ThemeMode.dark,
              ),
            ),
            PreviewPageId.s6NewReport => NewReportScreen(
              useMockPreview: true,
              previewState: NewReportPreviewState.values[_selectedStateIndex
                  .clamp(0, NewReportPreviewState.values.length - 1)],
              currentLanguageCode: widget.locale.languageCode,
              onLanguageSelected: (code) =>
                  widget.onLocaleChanged(Locale(code)),
              onThemeModeToggle: () => widget.onThemeModeChanged(
                Theme.of(context).brightness == Brightness.dark
                    ? ThemeMode.light
                    : ThemeMode.dark,
              ),
              onBack: () => setState(() {
                _selectedPage = previewPages[1]; // Back to S-0
                _selectedStateIndex = 0;
              }),
              onOpenLocationPicker: () => setState(() {
                _selectedPage = previewPages[5]; // S-6 Location Picker
                _selectedStateIndex = 0;
              }),
              onMyReportsTap: () => setState(() {
                _selectedPage = previewPages[6]; // S-7 My Reports
                _selectedStateIndex = 0;
              }),
            ),
            PreviewPageId.s6LocationPicker => LocationPickerOverlay(
              previewOffline: _selectedStateIndex == 1,
              currentLanguageCode: widget.locale.languageCode,
              onThemeModeToggle: () => widget.onThemeModeChanged(
                Theme.of(context).brightness == Brightness.dark
                    ? ThemeMode.light
                    : ThemeMode.dark,
              ),
              onClose: () => setState(() {
                _selectedPage = previewPages[4]; // Return to S-6
                _selectedStateIndex = 0;
              }),
              onConfirm: (lat, lng) {
                // TODO(integration): pass chosen coordinates back to NewReportController
                setState(() {
                  _selectedPage = previewPages[4]; // Return to S-6
                  _selectedStateIndex = 0;
                });
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    SnackBar(
                      content: Text(
                        '${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)}',
                      ),
                    ),
                  );
              },
            ),
            PreviewPageId.s7MyReports => MyReportsScreen(
              useMockPreview: true,
              previewState: MyReportsPreviewState.values[_selectedStateIndex
                  .clamp(0, MyReportsPreviewState.values.length - 1)],
              currentLanguageCode: widget.locale.languageCode,
              onLanguageSelected: (code) =>
                  widget.onLocaleChanged(Locale(code)),
              onThemeModeToggle: () => widget.onThemeModeChanged(
                Theme.of(context).brightness == Brightness.dark
                    ? ThemeMode.light
                    : ThemeMode.dark,
              ),
              onBackToNewReport: () => setState(() {
                _selectedPage = previewPages[4]; // Return to S-6 New Report
                _selectedStateIndex = 0;
              }),
            ),
            PreviewPageId.s2DailyRoute => DailyRouteScreen(
              useMockPreview: true,
              previewState: DailyRoutePreviewState.values[_selectedStateIndex
                  .clamp(0, DailyRoutePreviewState.values.length - 1)],
              currentLanguageCode: widget.locale.languageCode,
              onLanguageSelected: (code) =>
                  widget.onLocaleChanged(Locale(code)),
              onThemeModeToggle: () => widget.onThemeModeChanged(
                Theme.of(context).brightness == Brightness.dark
                    ? ThemeMode.light
                    : ThemeMode.dark,
              ),
              onTaskTap: (taskId) {
                // TODO(integration): connect task tap to S-5 TaskDetailsScreen
                setState(() {
                  _selectedPage = previewPages[8]; // S-5 Task Details
                  _selectedStateIndex = 0;
                });
              },
            ),
            PreviewPageId.s5TaskDetails => TaskDetailsScreen(
              useMockPreview: true,
              previewState: TaskDetailsPreviewState.values[_selectedStateIndex
                  .clamp(0, TaskDetailsPreviewState.values.length - 1)],
              currentLanguageCode: widget.locale.languageCode,
              onLanguageSelected: (code) =>
                  widget.onLocaleChanged(Locale(code)),
              onThemeModeToggle: () => widget.onThemeModeChanged(
                Theme.of(context).brightness == Brightness.dark
                    ? ThemeMode.light
                    : ThemeMode.dark,
              ),
              onBack: () => setState(() {
                _selectedPage = previewPages[7]; // Return to S-2 Daily Route
                _selectedStateIndex = 0;
              }),
            ),
            _ => _ScreenPlaceholderPreview(
              spec: _selectedPage,
              activeState: _selectedPage.states[_selectedStateIndex],
            ),
          },
        ),
      ),
    );
  }
}

class _SandboxControlBar extends StatelessWidget {
  const _SandboxControlBar({
    required this.selectedPage,
    required this.selectedStateIndex,
    required this.textScale,
    required this.viewport,
    required this.onPageSelected,
    required this.onStateSelected,
    required this.onTextScaleChanged,
    required this.onViewportChanged,
  });

  final PreviewPageSpec selectedPage;
  final int selectedStateIndex;
  final double textScale;
  final PreviewViewport viewport;
  final ValueChanged<PreviewPageSpec> onPageSelected;
  final ValueChanged<int> onStateSelected;
  final ValueChanged<double> onTextScaleChanged;
  final ValueChanged<PreviewViewport> onViewportChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      color: colors.surfaceCard,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final page in previewPages)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      label: Text('${page.code}: ${page.title}'),
                      selected: page.id == selectedPage.id,
                      onSelected: (_) => onPageSelected(page),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilterChip(
                label: Text(textScale > 1.0 ? 'Text 130%' : 'Text 100%'),
                selected: textScale > 1.0,
                onSelected: (v) => onTextScaleChanged(v ? 1.3 : 1.0),
              ),
              ChoiceChip(
                label: const Text('Responsive'),
                selected: viewport == PreviewViewport.responsive,
                onSelected: (_) =>
                    onViewportChanged(PreviewViewport.responsive),
              ),
              ChoiceChip(
                label: const Text('360×800'),
                selected: viewport == PreviewViewport.phone360x800,
                onSelected: (_) =>
                    onViewportChanged(PreviewViewport.phone360x800),
              ),
              ChoiceChip(
                label: const Text('412×915'),
                selected: viewport == PreviewViewport.phone412x915,
                onSelected: (_) =>
                    onViewportChanged(PreviewViewport.phone412x915),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < selectedPage.states.length; i++)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      label: Text(selectedPage.states[i]),
                      selected: i == selectedStateIndex,
                      onSelected: (_) => onStateSelected(i),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ViewportFrame extends StatelessWidget {
  const _ViewportFrame({
    required this.viewport,
    required this.textScale,
    required this.child,
  });

  final PreviewViewport viewport;
  final double textScale;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final scaledChild = MediaQuery(
      data: media.copyWith(textScaler: TextScaler.linear(textScale)),
      child: child,
    );

    final Size? fixedSize = switch (viewport) {
      PreviewViewport.responsive => null,
      PreviewViewport.phone360x800 => const Size(360, 800),
      PreviewViewport.phone412x915 => const Size(412, 915),
    };

    if (fixedSize == null) return scaledChild;

    final colors = context.appColors;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Container(
          width: fixedSize.width,
          height: fixedSize.height,
          decoration: BoxDecoration(
            color: colors.canvas,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: colors.cardBorder, width: 2),
          ),
          clipBehavior: Clip.antiAlias,
          child: scaledChild,
        ),
      ),
    );
  }
}

class _TokenGalleryView extends StatelessWidget {
  const _TokenGalleryView({required this.stateName});

  final String stateName;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final text = Theme.of(context).textTheme;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'CityLens AI Design Tokens ($stateName)',
                  style: text.titleLarge,
                ),
                const SizedBox(height: 6),
                Text(
                  'Soft 16–24 px corners, 1 px borders, >= 48 px touch targets, >= 4.5:1 contrast.',
                  style: text.bodySmall,
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _ColorSwatchPill(
                      label: 'Canvas',
                      color: colors.canvas,
                      textColor: colors.primaryInk,
                      borderColor: colors.cardBorder,
                    ),
                    _ColorSwatchPill(
                      label: 'Card / Input',
                      color: colors.surfaceCard,
                      textColor: colors.primaryInk,
                      borderColor: colors.cardBorder,
                    ),
                    _ColorSwatchPill(
                      label: 'Calm Tint',
                      color: colors.calmTint,
                      textColor: colors.onCalmTint,
                      borderColor: colors.calmAccent,
                    ),
                    _ColorSwatchPill(
                      label: 'AI / Urgent',
                      color: colors.urgentBadge,
                      textColor: colors.onUrgentBadge,
                      borderColor: colors.urgentAccent,
                    ),
                    _ColorSwatchPill(
                      label: 'Subtle Accent',
                      color: colors.subtleAccent,
                      textColor: colors.onSubtleAccent,
                      borderColor: colors.cardBorder,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Step 2 Shared Components', style: text.titleMedium),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const AppLogo(size: 64),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('AppLogo & Soft Badges', style: text.titleSmall),
                          const SizedBox(height: 6),
                          const Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              AiBadge(),
                              SeverityLabel(severity: 1),
                              SeverityLabel(severity: 3),
                              SeverityLabel(severity: 5),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    StatusChip(status: IssueStatus.received),
                    StatusChip(status: IssueStatus.planned),
                    StatusChip(status: IssueStatus.fixed),
                  ],
                ),
                const SizedBox(height: 14),
                AiCornerFrame(
                  child: SoftPhotoFrame(
                    onTap: () {
                      // TODO(integration): connect to NewReportController.capturePhoto
                    },
                  ),
                ),
                const SizedBox(height: 14),
                MapCard(
                  height: 160,
                  isOffline: stateName != 'Default Tokens',
                  onRetry: () {
                    // TODO(integration): retry map tile load
                  },
                  child: Container(
                    color: colors.calmTint.withValues(alpha: 0.35),
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.map_outlined,
                      size: 40,
                      color: colors.primaryInk,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                PrimaryButton(
                  label: 'PrimaryButton (>= 48 px)',
                  icon: Icons.send_outlined,
                  onPressed: () {
                    // TODO(integration): connect to primary screen CTA action
                  },
                ),
                const SizedBox(height: 10),
                SecondaryButton(
                  label: 'SecondaryButton (>= 48 px)',
                  icon: Icons.edit_location_alt_outlined,
                  onPressed: () {
                    // TODO(integration): connect to secondary action
                  },
                ),
                const SizedBox(height: 10),
                NavigateButton(
                  lat: 32.8191,
                  lng: 35.1744,
                  onPreviewTap: () {
                    // TODO(integration): connect to openNavigationApp
                  },
                ),
                const SizedBox(height: 12),
                const PriorityBreakdownText(
                  isUrgent: true,
                  text: 'דחופה · עדיפות 94: חומרה 5 (50) · 14 מדווחים (20) · ליד בית ספר (12) · גשם צפוי (12)',
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        for (final issue in mockPreviewIssues)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(issue.title, style: text.titleMedium),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: colors.severityColor(issue.severity),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'חומרה ${issue.severity}',
                          style: text.labelMedium?.copyWith(
                            color: colors.onSeverityColor(issue.severity),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(issue.description, style: text.bodyMedium),
                  const SizedBox(height: 8),
                  Text(issue.priorityReason, style: text.bodySmall),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _ScreenPlaceholderPreview extends StatelessWidget {
  const _ScreenPlaceholderPreview({
    required this.spec,
    required this.activeState,
  });

  final PreviewPageSpec spec;
  final String activeState;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final text = Theme.of(context).textTheme;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _PreviewBadge(
                  label: '${spec.code} • ${spec.roleLabel}',
                  background: colors.calmTint,
                  foreground: colors.onCalmTint,
                  border: colors.calmAccent,
                ),
                const SizedBox(height: 12),
                Text(spec.title, style: text.headlineSmall),
                const SizedBox(height: 8),
                Text('Active Preview State: $activeState', style: text.bodyLarge),
                const SizedBox(height: 8),
                Text(
                  'Ready for Step 2–3 UI implementation using local mock state.',
                  style: text.bodySmall,
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colors.urgentBadge,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: colors.urgentAccent),
                  ),
                  child: Text(
                    '// TODO(integration): connect to ${spec.integrationTarget}',
                    style: text.bodySmall?.copyWith(
                      color: colors.onUrgentBadge,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ColorSwatchPill extends StatelessWidget {
  const _ColorSwatchPill({
    required this.label,
    required this.color,
    required this.textColor,
    required this.borderColor,
  });

  final String label;
  final Color color;
  final Color textColor;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: textColor,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _PreviewBadge extends StatelessWidget {
  const _PreviewBadge({
    required this.label,
    required this.background,
    required this.foreground,
    required this.border,
  });

  final String label;
  final Color background;
  final Color foreground;
  final Color border;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: border),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: foreground,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
