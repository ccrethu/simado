import 'package:material_ui/material_ui.dart';

import 'commands.dart';

/// The menu button, made for the end of a bar, and the menu it opens:
/// the commands of [groups], with a line between the groups.
class EditorMenu extends StatelessWidget {
  const EditorMenu({super.key, required this.tooltip, required this.groups});

  final String tooltip;
  final List<List<Command>> groups;

  @override
  Widget build(BuildContext context) {
    return MenuAnchor(
      alignmentOffset: const Offset(0, 4),
      menuChildren: commandEntries(context, groups),
      builder: (context, controller, _) => IconButton(
        tooltip: tooltip,
        iconSize: 20,
        icon: const Icon(Icons.menu),
        onPressed: () =>
            controller.isOpen ? controller.close() : controller.open(),
      ),
    );
  }
}

/// The entries of a menu with the commands of [groups], with a line
/// between the groups.
List<Widget> commandEntries(BuildContext context, List<List<Command>> groups) =>
    [
      for (final (index, group) in groups.indexed) ...[
        if (index > 0) const Divider(),
        for (final command in group) _entry(context, command),
      ],
    ];

Widget _entry(BuildContext context, Command command) {
  final label = Text(command.label);
  final icon = command.icon == null ? null : Icon(command.icon);
  if (command.children.isNotEmpty) {
    return SubmenuButton(
      leadingIcon: icon,
      menuChildren: commandEntries(context, command.children),
      child: label,
    );
  }
  final run = command.enabled ? command.run : null;
  final selected = command.selected;
  if (selected != null) {
    return RadioMenuButton<bool>(
      value: true,
      groupValue: selected,
      shortcut: command.shortcut,
      onChanged: run == null ? null : (_) => run(),
      child: label,
    );
  }
  final detail = command.detail;
  return MenuItemButton(
    leadingIcon: icon,
    shortcut: command.shortcut,
    onPressed: run,
    trailingIcon: detail == null
        ? null
        : ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 280),
            child: Text(
              detail,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall!.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
    child: label,
  );
}
