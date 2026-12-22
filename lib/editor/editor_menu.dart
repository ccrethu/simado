import 'package:material_ui/material_ui.dart';

import 'commands.dart';

/// The button that floats in the corner and the menu it opens: the
/// commands of [groups], with a line between the groups.
class EditorMenu extends StatelessWidget {
  const EditorMenu({super.key, required this.tooltip, required this.groups});

  final String tooltip;
  final List<List<Command>> groups;

  @override
  Widget build(BuildContext context) {
    return MenuAnchor(
      alignmentOffset: const Offset(0, 4),
      menuChildren: [
        for (final (index, group) in groups.indexed) ...[
          if (index > 0) const Divider(),
          for (final command in group) _entry(command),
        ],
      ],
      builder: (context, controller, _) => IconButton.filledTonal(
        tooltip: tooltip,
        icon: const Icon(Icons.menu),
        onPressed: () =>
            controller.isOpen ? controller.close() : controller.open(),
      ),
    );
  }

  Widget _entry(Command command) {
    final run = command.enabled ? command.run : null;
    final selected = command.selected;
    if (selected != null) {
      return RadioMenuButton<bool>(
        value: true,
        groupValue: selected,
        shortcut: command.shortcut,
        onChanged: run == null ? null : (_) => run(),
        child: Text(command.label),
      );
    }
    return MenuItemButton(
      leadingIcon: Icon(command.icon),
      shortcut: command.shortcut,
      onPressed: run,
      child: Text(command.label),
    );
  }
}
