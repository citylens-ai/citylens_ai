import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../theme.dart';
import 'coverage_layer.dart';

/// Under the map of S-8: the switch of the coverage map and, when it is on,
/// what the marks mean and how many areas have each of them. The numbers also
/// say it to who cannot see the map.
class CoveragePanel extends StatelessWidget {
  const CoveragePanel({
    super.key,
    required this.isOn,
    required this.isLoading,
    required this.hasError,
    required this.areas,
    required this.onChanged,
  });

  final bool isOn;
  final bool isLoading;
  final bool hasError;
  final List<CoverageArea> areas;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    int count(CoverageAge age) => areas.where((area) => area.age == age).length;

    return Card(
      margin: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SwitchListTile(
            value: isOn,
            onChanged: onChanged,
            title: Text(l10n.coverageTitle, style: text.titleMedium),
            subtitle: Text(l10n.coverageSubtitle, style: text.bodyLarge),
          ),
          if (isOn)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: hasError
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.coverageLoadError, style: text.bodyLarge),
                        TextButton(
                          onPressed: () => onChanged(true),
                          child: Text(l10n.tryAgain),
                        ),
                      ],
                    )
                  : isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : areas.isEmpty
                  ? Text(l10n.coverageEmpty, style: text.bodyLarge)
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 8,
                      children: [
                        for (final age in CoverageAge.values)
                          Row(
                            spacing: 12,
                            children: [
                              _Mark(age: age),
                              Expanded(
                                child: Text(switch (age) {
                                  CoverageAge.recent => l10n.coverageRecent(
                                    count(age),
                                  ),
                                  CoverageAge.aging => l10n.coverageAging(
                                    count(age),
                                  ),
                                  CoverageAge.old => l10n.coverageOld(
                                    count(age),
                                  ),
                                }, style: text.bodyLarge),
                              ),
                            ],
                          ),
                        Text(l10n.coverageNever, style: text.bodyLarge),
                      ],
                    ),
            ),
        ],
      ),
    );
  }
}

/// An area as it looks on the map.
class _Mark extends StatelessWidget {
  const _Mark({required this.age});

  final CoverageAge age;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return CustomPaint(
      size: const Size(36, 28),
      painter: _MarkPainter(
        age: age,
        fill: age.color(colors).withValues(alpha: coverageFill),
        frame: colors.primaryInk,
      ),
    );
  }
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter({
    required this.age,
    required this.fill,
    required this.frame,
  });

  final CoverageAge age;
  final Color fill;
  final Color frame;

  @override
  void paint(Canvas canvas, Size size) {
    final box = (Offset.zero & size).deflate(1);
    canvas.drawRect(box, Paint()..color = fill);
    final line = Paint()
      ..color = frame
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    // The length of a dash and of a whole step; the same as on the map.
    final (dash, step) = switch (age) {
      CoverageAge.recent => (double.infinity, double.infinity),
      CoverageAge.aging => (6.0, 12.0),
      CoverageAge.old => (0.1, 4.5),
    };
    final edge = (Path()..addRect(box)).computeMetrics().single;
    for (var at = 0.0; at < edge.length; at += step) {
      canvas.drawPath(edge.extractPath(at, at + dash), line);
    }
  }

  @override
  bool shouldRepaint(_MarkPainter old) =>
      age != old.age || fill != old.fill || frame != old.frame;
}
