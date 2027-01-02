import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../widgets/app_buttons.dart';
import '../daily_route/daily_route_controller.dart';
import 'materials_list.dart';
import 'shift_controller.dart';

/// Under the daily route (S-2) during a shift: the materials list again, and
/// "End shift" (SF-26).
class ShiftBar extends StatelessWidget {
  const ShiftBar({super.key, required this.route, required this.shifts});

  final DailyRouteController route;
  final ShiftController shifts;

  Future<void> _confirmEnd(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final l10n = AppLocalizations.of(dialogContext);
        return AlertDialog(
          scrollable: true,
          title: Text(l10n.endShiftTitle),
          content: Text(l10n.endShiftMessage),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(l10n.cancel),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(l10n.endShift),
            ),
          ],
        );
      },
    );
    // Not when the worker signed out, or the shift ended, behind the dialog.
    if (confirmed == true && context.mounted) shifts.end();
  }

  void _showMaterials(BuildContext context) {
    final changes = Listenable.merge([route, shifts]);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: ListenableBuilder(
            listenable: changes,
            builder: (context, _) => MaterialsList(
              tasks: [
                for (final stop in route.plan?.stops ?? const [])
                  stop.issue.type,
              ],
              shifts: shifts,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      // Both as tall as the taller one, when a label takes two lines.
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Expanded(
              child: SecondaryButton(
                label: l10n.materialsTitle,
                icon: Icons.inventory_2_outlined,
                onPressed: () => _showMaterials(context),
              ),
            ),
            Expanded(
              child: SecondaryButton(
                label: l10n.endShift,
                icon: Icons.stop_circle_outlined,
                onPressed: () => _confirmEnd(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
