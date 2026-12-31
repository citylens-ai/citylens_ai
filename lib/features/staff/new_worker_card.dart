import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/notice_box.dart';
import '../auth/auth_fields.dart';
import '../auth/user_role.dart';
import 'staff_code.dart';
import 'staff_repository.dart';

/// The code and the first password of a new worker (SF-21). The password is
/// only here: it is not saved anywhere and cannot be shown again.
class NewWorkerCard extends StatelessWidget {
  const NewWorkerCard({super.key, required this.worker, required this.onDone});

  final NewWorker worker;
  final VoidCallback onDone;

  String _text(AppLocalizations l10n) => l10n.staffShareText(
    formatStaffCode(worker.code),
    worker.password,
    UserRole.crew.label(l10n),
  );

  Future<void> _copy(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: _text(l10n)));
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.copied)));
  }

  Future<void> _share(BuildContext context) async {
    // iPad opens the choice next to this rectangle.
    final box = context.findRenderObject() as RenderBox?;
    await SharePlus.instance.share(
      ShareParams(
        text: _text(AppLocalizations.of(context)),
        sharePositionOrigin: box == null
            ? null
            : box.localToGlobal(Offset.zero) & box.size,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              liveRegion: true,
              child: Text(
                l10n.staffCreatedTitle(bidiIsolate(worker.name)),
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            const SizedBox(height: 16),
            NoticeBox(
              text: l10n.staffPasswordOnce,
              icon: Icons.warning_amber_outlined,
              needsAttention: true,
            ),
            const SizedBox(height: 16),
            FieldTitle(l10n.staffCodeLabel),
            _Secret(formatStaffCode(worker.code)),
            const SizedBox(height: 16),
            FieldTitle(l10n.staffFirstPasswordLabel),
            _Secret(worker.password),
            const SizedBox(height: 16),
            SecondaryButton(
              icon: Icons.copy_outlined,
              label: l10n.copy,
              onPressed: () => _copy(context),
            ),
            const SizedBox(height: 8),
            SecondaryButton(
              icon: Icons.share_outlined,
              label: l10n.share,
              onPressed: () => _share(context),
            ),
            const SizedBox(height: 16),
            PrimaryButton(label: l10n.done, onPressed: onDone),
          ],
        ),
      ),
    );
  }
}

/// Letters that are easy to tell apart, always left-to-right.
class _Secret extends StatelessWidget {
  const _Secret(this.value);

  final String value;

  @override
  Widget build(BuildContext context) => Text(
    value,
    textDirection: TextDirection.ltr,
    textAlign: TextAlign.center,
    style: Theme.of(context).textTheme.headlineSmall
        ?.copyWith(fontFamily: 'monospace', letterSpacing: 1.5),
  );
}
