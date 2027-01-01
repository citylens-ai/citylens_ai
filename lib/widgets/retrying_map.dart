import 'package:flutter_map/flutter_map.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../theme.dart';

/// The rounded frame of a map above a list (S-2, S-8, S-9). When map tiles
/// fail to load (no network, OSM refused), a message with "Try again" covers
/// the map; the list below it stays (US-4, US-13).
class RetryingMap extends StatefulWidget {
  const RetryingMap({super.key, required this.builder, this.height});

  /// Builds the map, which must pass the callback on to its tiles.
  final Widget Function(BuildContext context, ErrorTileCallBack onTileError)
  builder;

  /// Null: as tall as the parent allows.
  final double? height;

  @override
  State<RetryingMap> createState() => _RetryingMapState();
}

class _RetryingMapState extends State<RetryingMap> {
  bool _tilesFailed = false;

  /// A new key makes FlutterMap load all tiles again ("Try again").
  int _attempt = 0;

  void _onTileError(TileImage tile, Object error, StackTrace? stack) {
    // Called during the map's build: change the state after the frame.
    if (_tilesFailed) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _tilesFailed = true);
    });
  }

  void _retry() => setState(() {
    _tilesFailed = false;
    _attempt++;
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Container(
      height: widget.height,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(24)),
      // Above the map: a border under it would be covered by the tiles.
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: context.appColors.cardBorder),
      ),
      child: SizedBox.expand(
        child: Stack(
          children: [
            KeyedSubtree(
              key: ValueKey(_attempt),
              child: widget.builder(context, _onTileError),
            ),
            if (_tilesFailed)
              Positioned.fill(
                child: ColoredBox(
                  color: theme.colorScheme.surface.withValues(alpha: 0.92),
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            l10n.mapLoadFailed,
                            style: theme.textTheme.bodyLarge,
                            textAlign: TextAlign.center,
                          ),
                          TextButton(
                            onPressed: _retry,
                            child: Text(l10n.tryAgain),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
