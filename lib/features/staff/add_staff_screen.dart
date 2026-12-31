import 'package:material_ui/material_ui.dart';

import '../../data/app_services.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/notice_box.dart';
import '../../widgets/plain_header.dart';
import '../auth/auth_fields.dart';
import '../auth/auth_layout.dart';
import '../auth/auth_validators.dart';
import '../profile/profile_name.dart';
import 'new_worker_card.dart';
import 'staff_labels.dart';
import 'staff_repository.dart';

/// S-14: the manager adds a worker (SF-21): the name and, if there is one, the
/// email. After it the code and the first password are shown, once.
class AddStaffScreen extends StatefulWidget {
  const AddStaffScreen({super.key});

  @override
  State<AddStaffScreen> createState() => _AddStaffScreenState();
}

class _AddStaffScreenState extends State<AddStaffScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _repeat = TextEditingController();

  bool _busy = false;
  StaffFailure? _failure;

  /// Kept between tries, so that a second one continues the first.
  NewWorker? _worker;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    // The note about a worker without an email follows the field.
    _email.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _repeat.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (_busy) return;
    setState(() => _failure = null);
    if (!validateAndShowErrors(_formKey)) return;
    FocusScope.of(context).unfocus();

    final name = normalizeName(_name.text);
    final typed = normalizeEmail(_email.text);
    final email = typed.isEmpty ? null : typed;
    // Other details are another worker, unless the account already exists.
    var worker = _worker;
    if (worker == null || worker.name != name || worker.email != email) {
      worker = NewWorker(name: name, email: email);
    }
    setState(() {
      _worker = worker;
      _busy = true;
    });
    try {
      await AppServices.of(context).staff!.add(worker);
      if (mounted) setState(() => _ready = true);
    } on StaffException catch (e) {
      if (mounted) setState(() => _failure = e.failure);
    } catch (_) {
      // Not logged: the error could name the worker.
      if (mounted) setState(() => _failure = StaffFailure.unknown);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// The password is gone after this, so Back asks first.
  Future<void> _close() async {
    final l10n = AppLocalizations.of(context);
    final navigator = Navigator.of(context);
    final close = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(l10n.staffCloseTitle),
        content: Text(l10n.staffCloseText),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.staffCloseYes),
          ),
        ],
      ),
    );
    if ((close ?? false) && mounted) navigator.pop();
  }

  Widget _form(AppLocalizations l10n) {
    // An account that was started keeps its details until it is finished.
    final started = _worker?.uid != null;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FieldTitle(l10n.staffNameLabel),
              TextFormField(
                controller: _name,
                enabled: !_busy && !started,
                keyboardType: TextInputType.name,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.person_outline),
                  errorMaxLines: 3,
                ),
                validator: (value) => normalizeName(value ?? '').isEmpty
                    ? l10n.staffNameRequired
                    : isNameTooLong(value ?? '')
                    ? l10n.nameTooLong(maxNameLength)
                    : null,
              ),
              const SizedBox(height: 16),
              FieldTitle(l10n.staffEmailOptional),
              EmailField(
                controller: _email,
                enabled: !_busy && !started,
                optional: true,
              ),
              const SizedBox(height: 16),
              if (_email.text.trim().isEmpty)
                NoticeBox(text: l10n.staffNoEmailNote)
              else ...[
                FieldTitle(l10n.staffEmailRepeat),
                EmailField(
                  controller: _repeat,
                  enabled: !_busy && !started,
                  textInputAction: TextInputAction.done,
                  // Typed twice: a wrong address would belong to a stranger.
                  sameAs: () => _email.text,
                ),
              ],
              const SizedBox(height: 16),
              Text(
                l10n.staffNeedsConnection,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 16),
              if (_failure case final failure?) ...[
                AuthErrorBanner(failure.message(l10n)),
                const SizedBox(height: 12),
              ],
              PrimaryButton(
                label: _failure == null ? l10n.staffCreate : l10n.staffTryAgain,
                isLoading: _busy,
                onPressed: _create,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PopScope(
      // While the account is being made, leaving could lose its password.
      canPop: !_busy && !_ready,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _ready) _close();
      },
      child: Scaffold(
        body: Column(
          children: [
            PlainHeader(
              title: l10n.staffAdd,
              leading: const BackButton(),
              actions: const [],
            ),
            Expanded(
              child: SafeArea(
                top: false,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  child: Center(
                    child: SizedBox(
                      width: 440,
                      child: _ready
                          ? NewWorkerCard(worker: _worker!, onDone: _close)
                          : _form(l10n),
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
