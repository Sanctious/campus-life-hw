import 'package:flutter/material.dart';

import '../../core/l10n/l10n_ext.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/inputs.dart';
import '../../data/repositories/activity_repository.dart';

class _Row {
  _Row({this.id, String text = '', this.done = false}) : controller = TextEditingController(text: text);

  final int? id;
  final TextEditingController controller;
  bool done;
}

/// Holds the editable checklist rows of a form (questions or phase tasks).
class ChecklistEditorController extends ChangeNotifier {
  final List<_Row> _rows = [];

  void load(List<ChecklistDraft> drafts) {
    for (final r in _rows) {
      r.controller.dispose();
    }
    _rows
      ..clear()
      ..addAll(drafts.map((d) => _Row(id: d.id, text: d.title, done: d.done)));
    notifyListeners();
  }

  void add() {
    _rows.add(_Row());
    notifyListeners();
  }

  void setDone(int i, bool done) {
    _rows[i].done = done;
    notifyListeners();
  }

  void removeAt(int i) {
    _rows.removeAt(i).controller.dispose();
    notifyListeners();
  }

  List<ChecklistDraft> get drafts => [
        for (final r in _rows)
          if (r.controller.text.trim().isNotEmpty)
            ChecklistDraft(id: r.id, title: r.controller.text.trim(), done: r.done),
      ];

  @override
  void dispose() {
    for (final r in _rows) {
      r.controller.dispose();
    }
    super.dispose();
  }
}

/// Editable list of checklist rows with add/remove.
class ChecklistEditor extends StatelessWidget {
  const ChecklistEditor({
    super.key,
    required this.controller,
    required this.label,
    required this.itemHint,
    required this.addLabel,
  });

  final ChecklistEditorController controller;
  final String label;
  final String itemHint;
  final String addLabel;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FieldLabel(label),
          for (var i = 0; i < controller._rows.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.s8),
              child: Row(
                children: [
                  Checkbox(
                    value: controller._rows[i].done,
                    onChanged: (v) => controller.setDone(i, v ?? false),
                  ),
                  Expanded(
                    child: AppTextField(
                      controller: controller._rows[i].controller,
                      hint: itemHint,
                      textInputAction: TextInputAction.next,
                    ),
                  ),
                  IconButton(
                    tooltip: context.l10n.actionRemove,
                    icon: Icon(Icons.remove_circle_outline_rounded, color: t.error),
                    onPressed: () => controller.removeAt(i),
                  ),
                ],
              ),
            ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: controller.add,
              icon: const Icon(Icons.add_rounded),
              label: Text(addLabel, style: context.text.labelLarge?.copyWith(color: t.primary)),
            ),
          ),
        ],
      ),
    );
  }
}
