import 'package:material_ui/material_ui.dart';

import '../data/mock_data.dart';
import '../l10n/app_localizations.dart';
import '../l10n/labels.dart';
import '../models/detection.dart';
import '../models/issue.dart';
import '../widgets/demo_snack_bar.dart';
import '../widgets/language_menu_button.dart';
import '../widgets/placeholder_box.dart';

/// S-4: the crew reviews AI detections after a drive: approve or reject.
class DetectionsReviewScreen extends StatefulWidget {
  const DetectionsReviewScreen({super.key});

  @override
  State<DetectionsReviewScreen> createState() => _DetectionsReviewScreenState();
}

class _DetectionsReviewScreenState extends State<DetectionsReviewScreen> {
  final List<Detection> _detections = mockDetections;

  int _index = 0;
  late IssueType _type;
  late int _severity;

  Detection get _current => _detections[_index];

  @override
  void initState() {
    super.initState();
    _load(0);
  }

  /// Shows detection [index] and resets the dropdowns to the AI values.
  void _load(int index) {
    _index = index;
    _type = _current.type;
    _severity = _current.severity;
  }

  void _next() {
    setState(() => _load((_index + 1) % _detections.length));
  }

  void _decide({required bool approved}) {
    final l10n = AppLocalizations.of(context);
    showDemoSnackBar(
      context,
      approved ? l10n.detectionApproved : l10n.detectionRejected,
    );
    _next();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.detectionsReviewTitle),
        actions: [
          Text(
            l10n.detectionCounter(_index + 1, _detections.length),
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(width: 8),
          const LanguageMenuButton(),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          PlaceholderBox(label: l10n.detectionPhoto, icon: Icons.blur_on),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  // The key changes with the detection, so the dropdown
                  // starts again from the new initialValue.
                  DropdownButtonFormField<IssueType>(
                    key: ValueKey('type-$_index'),
                    isExpanded: true,
                    initialValue: _type,
                    decoration: InputDecoration(labelText: l10n.typeLabel),
                    items: [
                      for (final type in IssueType.values)
                        DropdownMenuItem(
                          value: type,
                          child: Text(type.label(l10n)),
                        ),
                    ],
                    onChanged: (value) => setState(() => _type = value!),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    key: ValueKey('severity-$_index'),
                    isExpanded: true,
                    initialValue: _severity,
                    decoration: InputDecoration(labelText: l10n.severityLabel),
                    items: [
                      for (var level = 1; level <= 5; level++)
                        DropdownMenuItem(value: level, child: Text('$level')),
                    ],
                    onChanged: (value) => setState(() => _severity = value!),
                  ),
                ],
              ),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.location_on),
              title: Text(_current.place),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _decide(approved: true),
                  icon: const Icon(Icons.check),
                  label: Text(l10n.approve),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _decide(approved: false),
                  icon: const Icon(Icons.close),
                  label: Text(l10n.reject),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: _next,
              icon: const Icon(Icons.navigate_next),
              label: Text(l10n.nextDetection),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: OutlinedButton(
            // S-3 was replaced by this screen, so pop returns to S-2.
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.finishAndReturn),
          ),
        ),
      ),
    );
  }
}
