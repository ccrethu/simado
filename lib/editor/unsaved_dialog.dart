import 'package:material_ui/material_ui.dart';

import '../texts/l10n_context.dart';

/// What to do with changes that are not saved.
enum Unsaved { save, discard, cancel }

/// Asks what to do with the changes of the document called [name] (null
/// for one that was never saved). Closing the question means [Unsaved.cancel].
Future<Unsaved> askUnsaved(BuildContext context, String? name) async {
  final l = context.l10n;
  final answer = await showDialog<Unsaved>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l.unsavedTitle),
      content: Text(name == null ? l.unsavedBodyUntitled : l.unsavedBody(name)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, Unsaved.discard),
          child: Text(l.discard),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, Unsaved.cancel),
          child: Text(l.cancel),
        ),
        FilledButton(
          autofocus: true,
          onPressed: () => Navigator.pop(context, Unsaved.save),
          child: Text(l.save),
        ),
      ],
    ),
  );
  return answer ?? Unsaved.cancel;
}
