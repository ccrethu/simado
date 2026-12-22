import 'package:material_ui/material_ui.dart';

import '../texts/l10n_context.dart';
import 'document.dart';
import 'open_documents.dart';

/// The open documents as tabs in a row, with a button for a new one. A
/// click shows a document, its cross closes it ([onClose] asks first).
class TabStrip extends StatelessWidget {
  const TabStrip({
    super.key,
    required this.documents,
    required this.onClose,
    required this.atBottom,
  });

  final OpenDocuments documents;
  final ValueChanged<Document> onClose;

  /// Whether the strip lies below the text: the mark of the active tab is
  /// then on its upper edge, towards the text.
  final bool atBottom;

  static const height = 36.0;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surfaceContainer,
      child: SizedBox(
        height: height,
        child: Row(
          children: [
            Flexible(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final document in documents.all)
                      _Tab(
                        key: ObjectKey(document),
                        document: document,
                        active: document == documents.active,
                        atBottom: atBottom,
                        onTap: () => documents.activate(document),
                        onClose: () => onClose(document),
                      ),
                  ],
                ),
              ),
            ),
            IconButton(
              tooltip: l.menuNew,
              iconSize: 18,
              icon: const Icon(Icons.add),
              onPressed: documents.addNew,
            ),
          ],
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    super.key,
    required this.document,
    required this.active,
    required this.atBottom,
    required this.onTap,
    required this.onClose,
  });

  final Document document;
  final bool active;
  final bool atBottom;
  final VoidCallback onTap;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final name = document.name ?? l.untitled;
    final mark = BorderSide(
      color: active ? colors.primary : Colors.transparent,
      width: 2,
    );
    return Semantics(
      selected: active,
      child: Tooltip(
        message: document.path ?? name,
        waitDuration: const Duration(milliseconds: 600),
        child: InkWell(
          onTap: onTap,
          child: Container(
            height: TabStrip.height,
            padding: const EdgeInsetsDirectional.only(start: 12, end: 4),
            decoration: BoxDecoration(
              color: active ? colors.surface : null,
              border: atBottom ? Border(top: mark) : Border(bottom: mark),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 220),
                  child: Text(
                    document.modified ? l.tabChanged(name) : name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium!.copyWith(
                      color: active
                          ? colors.onSurface
                          : colors.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                IconButton(
                  tooltip: l.tabClose(name),
                  iconSize: 14,
                  visualDensity: VisualDensity.compact,
                  constraints: const BoxConstraints.tightFor(
                    width: 24,
                    height: 24,
                  ),
                  padding: EdgeInsets.zero,
                  icon: const Icon(Icons.close),
                  onPressed: onClose,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
