import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Something the user can do in the window. The menu and the keyboard are
/// both made from the same list of commands, so they cannot differ.
class Command {
  const Command({
    required this.label,
    required VoidCallback this.run,
    this.shortcut,
    this.icon,
    this.detail,
    this.selected,
    this.enabled = true,
  }) : children = const [];

  /// An entry that opens a further menu of [children], in groups.
  const Command.submenu({
    required this.label,
    required this.children,
    this.icon,
  }) : run = null,
       shortcut = null,
       detail = null,
       selected = null,
       enabled = true;

  final String label;
  final IconData? icon;

  /// The key that does it, if it has one.
  final SingleActivator? shortcut;

  /// What it does; null for a submenu.
  final VoidCallback? run;

  /// More about it in fewer words, shown beside the label (a file's
  /// folder).
  final String? detail;

  /// For one of several choices (the views): whether it is the one in
  /// use. Null for a command that is no choice.
  final bool? selected;

  /// Whether it can be done now.
  final bool enabled;

  /// The groups of a submenu; empty for a command.
  final List<List<Command>> children;
}

/// A key with Command on a Mac and Control elsewhere.
SingleActivator commandKey(LogicalKeyboardKey key, {bool shift = false}) {
  final mac = defaultTargetPlatform == TargetPlatform.macOS;
  return SingleActivator(key, control: !mac, meta: mac, shift: shift);
}

/// The keys of the commands in [groups] (and their submenus) that can be
/// done now.
Map<ShortcutActivator, VoidCallback> shortcutsOf(List<List<Command>> groups) {
  return {
    for (final group in groups)
      for (final command in group) ...{
        if (command.enabled && command.shortcut != null && command.run != null)
          command.shortcut!: command.run!,
        ...shortcutsOf(command.children),
      },
  };
}
