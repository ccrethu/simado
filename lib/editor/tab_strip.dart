import 'package:material_ui/material_ui.dart';

import '../texts/l10n_context.dart';
import 'commands.dart';
import 'document.dart';
import 'editor_menu.dart';
import 'open_documents.dart';
import 'pane_bar.dart';

/// The open documents as tabs in a row, with a button for a new one, to
/// lie in a [PaneBar]. A click shows a document, its cross closes it
/// ([onClose] asks first), and the other mouse button opens a menu of the
/// commands that [menuOf] gives for it.
class TabStrip extends StatelessWidget {
  const TabStrip({
    super.key,
    required this.documents,
    required this.onClose,
    required this.menuOf,
  });

  final OpenDocuments documents;
  final ValueChanged<Document> onClose;
  final List<List<Command>> Function(Document document) menuOf;

  @override
  Widget build(BuildContext context) {
    return Row(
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
                    onTap: () => documents.activate(document),
                    onClose: () => onClose(document),
                    menu: () => menuOf(document),
                  ),
              ],
            ),
          ),
        ),
        IconButton(
          tooltip: context.l10n.menuNew,
          iconSize: 18,
          icon: const Icon(Icons.add),
          onPressed: documents.addNew,
        ),
      ],
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    super.key,
    required this.document,
    required this.active,
    required this.onTap,
    required this.onClose,
    required this.menu,
  });

  final Document document;
  final bool active;
  final VoidCallback onTap;
  final VoidCallback onClose;
  final List<List<Command>> Function() menu;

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
    return MenuAnchor(
      menuChildren: commandEntries(context, menu()),
      builder: (context, controller, child) => GestureDetector(
        onSecondaryTapUp: (details) =>
            controller.open(position: details.localPosition),
        child: child,
      ),
      child: _tab(context, name, mark),
    );
  }

  Widget _tab(BuildContext context, String name, BorderSide mark) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Semantics(
      selected: active,
      child: Tooltip(
        message: document.path ?? name,
        waitDuration: const Duration(milliseconds: 600),
        child: InkWell(
          onTap: onTap,
          child: Container(
            height: PaneBar.height,
            padding: const EdgeInsetsDirectional.only(start: 12, end: 4),
            decoration: BoxDecoration(
              color: active ? colors.surface : null,
              border: Border(bottom: mark),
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
