import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../../models/issue.dart';
import '../../routes.dart';
import '../../theme.dart';
import 'status_news.dart';

/// Knows which screen is on top, so that [StatusNewsBanner] never lies over a
/// dialog, a sheet or a camera.
class TopRouteObserver extends NavigatorObserver {
  final List<Route<dynamic>> _routes = [];

  /// The name of the screen on top; null while a dialog, a sheet or a screen
  /// without a name (camera, choosing a place) is there.
  final ValueNotifier<String?> name = ValueNotifier(null);

  void _update() {
    final top = _routes.lastOrNull;
    final topName = top is PageRoute ? top.settings.name : null;
    // Routes can change while widgets are being built.
    WidgetsBinding.instance.addPostFrameCallback((_) => name.value = topName);
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _routes.add(route);
    _update();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      didRemove(route, previousRoute);

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _routes.remove(route);
    _update();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    final index = oldRoute == null ? -1 : _routes.indexOf(oldRoute);
    if (newRoute != null && index >= 0) _routes[index] = newRoute;
    _update();
  }
}

/// The message of SF-23 (FR-8) over [child]: what happened to the resident's
/// reports, with a button that opens them in S-7.
///
/// It stays until the resident closes it: a message that hides itself is easily
/// missed, and it is shown only once.
class StatusNewsBanner extends StatefulWidget {
  const StatusNewsBanner({
    super.key,
    required this.news,
    required this.topRoute,
    required this.navigatorKey,
    required this.child,
  });

  final StatusNews news;
  final ValueNotifier<String?> topRoute;
  final GlobalKey<NavigatorState> navigatorKey;
  final Widget child;

  /// The home screen (S-6), S-7 and S-9. Not where the resident is typing a
  /// correction or a password: the button would leave that screen.
  static const Set<String> _screens = {
    AppRoutes.login,
    AppRoutes.myReports,
    AppRoutes.villageMap,
  };

  @override
  State<StatusNewsBanner> createState() => _StatusNewsBannerState();
}

class _StatusNewsBannerState extends State<StatusNewsBanner>
    with WidgetsBindingObserver {
  late final Listenable _changes = Listenable.merge([
    widget.news,
    widget.topRoute,
  ]);

  /// False while the phone's camera or another app is in front.
  bool _inFront = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) =>
      setState(() => _inFront = state == AppLifecycleState.resumed);

  void _open(List<Issue> changes) {
    widget.news.dismiss();
    // Like the side menu: one screen above the home screen.
    widget.navigatorKey.currentState?.pushNamedAndRemoveUntil(
      AppRoutes.myReports,
      (route) => route.isFirst,
      arguments: {for (final issue in changes) issue.id},
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _changes,
    builder: (context, child) {
      final changes = widget.news.changes;
      final isShown =
          _inFront &&
          changes.isNotEmpty &&
          StatusNewsBanner._screens.contains(widget.topRoute.value);
      if (isShown) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) widget.news.markShown();
        });
      }
      return Stack(
        children: [
          child!,
          if (isShown)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                bottom: false,
                minimum: const EdgeInsets.all(12),
                child: _Message(
                  changes: changes,
                  onOpen: () => _open(changes),
                  onClose: widget.news.dismiss,
                ),
              ),
            ),
        ],
      );
    },
    child: widget.child,
  );
}

class _Message extends StatelessWidget {
  const _Message({
    required this.changes,
    required this.onOpen,
    required this.onClose,
  });

  final List<Issue> changes;
  final VoidCallback onOpen;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final ink = colors.onCalmTint;
    final single = changes.length == 1 ? changes.single : null;

    // liveRegion: a screen reader reads it when it appears.
    return Semantics(
      liveRegion: true,
      container: true,
      child: Material(
        elevation: 6,
        color: colors.calmTint,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: colors.calmAccent),
        ),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 4, 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    single?.status == IssueStatus.planned
                        ? Icons.build
                        : Icons.check_circle_outline,
                    color: ink,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      single == null
                          ? l10n.statusNewsMany(changes.length)
                          : l10n.statusNewsOne(
                              single.type.label(l10n),
                              single.status.label(l10n),
                            ),
                      style: textTheme.bodyLarge?.copyWith(color: ink),
                    ),
                  ),
                  // No tooltip: this is above the Navigator, where tooltips have
                  // no place to be drawn.
                  IconButton(
                    onPressed: onClose,
                    icon: Icon(
                      Icons.close,
                      color: ink,
                      semanticLabel: MaterialLocalizations.of(context)
                          .closeButtonLabel,
                    ),
                  ),
                ],
              ),
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: ink,
                  minimumSize: const Size(48, 48),
                ),
                onPressed: onOpen,
                child: Text(
                  l10n.statusNewsOpen(changes.length),
                  style: textTheme.labelLarge?.copyWith(
                    color: ink,
                    fontWeight: FontWeight.w700,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
