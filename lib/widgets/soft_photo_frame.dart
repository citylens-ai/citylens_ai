import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// 20–24 px rounded photo capture / preview container with a 1 px soft border
/// and an on-device face & license-plate blur privacy badge.
class SoftPhotoFrame extends StatelessWidget {
  const SoftPhotoFrame({
    super.key,
    this.child,
    this.onTap,
    this.aspectRatio = 4 / 3,
    this.borderRadius = 22,
    this.emptyTitle = 'צלם תמונה',
    this.privacyNote = 'טשטוש פנים ולוחיות מתבצע במכשיר',
    this.showPrivacyBadge = true,
  });

  /// Captured photo or live camera widget; when null, shows the calm prompt.
  final Widget? child;
  final VoidCallback? onTap;
  final double aspectRatio;
  final double borderRadius;
  final String emptyTitle;
  final String privacyNote;
  final bool showPrivacyBadge;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final text = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(borderRadius);

    return Semantics(
      button: onTap != null,
      label: emptyTitle,
      child: Material(
        color: colors.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: colors.cardBorder),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: AspectRatio(
            aspectRatio: aspectRatio,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (child != null)
                  child!
                else
                  Container(
                    color: colors.calmTint.withValues(alpha: 0.45),
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: colors.calmTint,
                            shape: BoxShape.circle,
                            border: Border.all(color: colors.calmAccent),
                          ),
                          child: Icon(
                            Icons.photo_camera_outlined,
                            size: 28,
                            color: colors.onCalmTint,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          emptyTitle,
                          textAlign: TextAlign.center,
                          style: text.titleMedium?.copyWith(
                            color: colors.primaryInk,
                          ),
                        ),
                      ],
                    ),
                  ),
                if (showPrivacyBadge)
                  PositionedDirectional(
                    bottom: 12,
                    start: 12,
                    end: 12,
                    child: Align(
                      alignment: AlignmentDirectional.bottomStart,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: ShapeDecoration(
                          color: colors.surfaceCard.withValues(alpha: 0.94),
                          shape: StadiumBorder(
                            side: BorderSide(color: colors.cardBorder),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.verified_user_outlined,
                              size: 16,
                              color: colors.primaryInk,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                privacyNote,
                                style: text.labelMedium?.copyWith(
                                  color: colors.primaryInk,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
