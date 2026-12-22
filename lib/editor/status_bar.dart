import 'package:material_ui/material_ui.dart';
import 'package:simado_text/simado_text.dart';

import '../texts/l10n_context.dart';
import 'document.dart';

/// The line at the bottom: the file, whether it has changes, where the
/// cursor is and how many words the text has.
class StatusBar extends StatelessWidget {
  const StatusBar({super.key, required this.document});

  final Document document;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    return DefaultTextStyle(
      style: theme.textTheme.bodySmall!.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Row(
          children: [
            Expanded(
              child: ListenableBuilder(
                listenable: document,
                builder: (context, _) {
                  final name = document.path ?? l.untitled;
                  return Text(
                    document.modified ? l.changedMark(name) : name,
                    overflow: TextOverflow.ellipsis,
                  );
                },
              ),
            ),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: document.text,
              builder: (context, value, _) {
                final cursor = lineAndColumn(
                  value.text,
                  value.selection.isValid ? value.selection.extentOffset : 0,
                );
                return Text(
                  '${l.statusPosition(cursor.line, cursor.column)}   '
                  '${l.statusWords(countWords(value.text))}',
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
