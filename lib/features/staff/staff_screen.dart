import 'package:material_ui/material_ui.dart';

import '../../data/app_services.dart';
import '../../l10n/app_localizations.dart';
import '../../routes.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/language_menu_button.dart';
import '../../widgets/message_card.dart';
import '../../widgets/plain_header.dart';
import '../appearance/appearance_button.dart';
import 'staff_card.dart';
import 'staff_repository.dart';

/// S-13: the workers of the manager (SF-21): who they are, their codes, and
/// adding, removing and restoring them.
class StaffScreen extends StatefulWidget {
  const StaffScreen({super.key});

  @override
  State<StaffScreen> createState() => _StaffScreenState();
}

class _StaffScreenState extends State<StaffScreen> {
  /// Created once, not on every build.
  Stream<List<StaffMember>>? _staff;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _staff ??= AppServices.of(context).staff!.watchCrew();
  }

  Widget _message(IconData icon, String text) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: MessageCard(icon: icon, title: text),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      drawer: const AppDrawer(),
      body: Column(
        children: [
          PlainHeader(
            title: l10n.staffTitle,
            leading: const DrawerButton(),
            actions: const [
              AppearanceButton(),
              LanguageMenuButton(iconOnly: true),
            ],
          ),
          Expanded(
            child: StreamBuilder(
              stream: _staff,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return _message(
                    Icons.cloud_off_outlined,
                    l10n.staffLoadError,
                  );
                }
                return switch (snapshot.data) {
                  null => const Center(child: CircularProgressIndicator()),
                  [] => _message(Icons.groups_outlined, l10n.staffEmpty),
                  final staff => ListView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                    children: [
                      for (final member in staff)
                        StaffCard(key: ValueKey(member.uid), member: member),
                    ],
                  ),
                };
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: PrimaryButton(
            icon: Icons.person_add_alt_outlined,
            label: l10n.staffAdd,
            onPressed: () => Navigator.pushNamed(context, AppRoutes.addStaff),
          ),
        ),
      ),
    );
  }
}
