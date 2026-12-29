import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme.dart';

/// "32.71000, 35.56000", always left to right. Five decimals are about 1 m.
class CoordinatesText extends StatelessWidget {
  const CoordinatesText(this.point, {super.key});

  final LatLng point;

  @override
  Widget build(BuildContext context) => Text(
    '${point.latitude.toStringAsFixed(5)}, '
    '${point.longitude.toStringAsFixed(5)}',
    textDirection: TextDirection.ltr,
    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
      color: context.appColors.mutedText,
      // Digits of equal width: the text does not shake while the map moves.
      fontFeatures: const [FontFeature.tabularFigures()],
    ),
  );
}
