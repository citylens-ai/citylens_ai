import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'osm_layers.dart';

/// Soft-edged OpenStreetMap container (20–24 px radius, 1 px border) with
/// visible "© OpenStreetMap contributors" attribution and an offline fallback.
class MapCard extends StatelessWidget {
  const MapCard({
    super.key,
    required this.child,
    this.height = 220,
    this.borderRadius = 22,
    this.isOffline = false,
    this.offlineMessage = 'המפה לא נטענה במצב לא מקוון',
    this.retryLabel = 'נסה שוב',
    this.onRetry,
  });

  /// The live [FlutterMap] or preview map layer.
  final Widget child;
  final double height;
  final double borderRadius;
  final bool isOffline;
  final String offlineMessage;
  final String retryLabel;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final text = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(borderRadius);

    return Container(
      height: height,
      decoration: BoxDecoration(
        color: colors.surfaceCard,
        borderRadius: radius,
        border: Border.all(color: colors.cardBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (!isOffline)
            child
          else
            Container(
              color: colors.calmTint.withValues(alpha: 0.4),
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.cloud_off_outlined,
                    size: 32,
                    color: colors.mutedText,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    offlineMessage,
                    textAlign: TextAlign.center,
                    style: text.bodyMedium?.copyWith(color: colors.primaryInk),
                  ),
                  if (onRetry != null) ...[
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: onRetry,
                      icon: const Icon(Icons.refresh),
                      label: Text(retryLabel),
                    ),
                  ],
                ],
              ),
            ),
          PositionedDirectional(
            bottom: 8,
            end: 8,
            child: IgnorePointer(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: ShapeDecoration(
                  color: colors.surfaceCard.withValues(alpha: 0.9),
                  shape: StadiumBorder(
                    side: BorderSide(color: colors.cardBorder),
                  ),
                ),
                child: Text(
                  OsmTiles.attribution,
                  style: text.bodySmall?.copyWith(
                    fontSize: 12,
                    color: colors.primaryInk,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
