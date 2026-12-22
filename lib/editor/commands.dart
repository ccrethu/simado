import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Something the user can do in the window. The menu and the keyboard are
/// both made from the same list of commands, so they cannot differ.
class Command {
  const Command({
    required this.label,
    required this.shortcut,
    required this.run,
    this.icon,
    this.selected,
    this.enabled = true,
  });

  final String label;
  final IconData? icon;
  final SingleActivator shortcut;
  final VoidCallback run;

  /// For one of several choices (the views): whether it is the one in
  /// use. Null for a command that is no choice.
  final bool? selected;

  /// Whether it can be done now.
  final bool enabled;
}

/// A key with Command on a Mac and Control elsewhere.
SingleActivator commandKey(LogicalKeyboardKey key, {bool shift = false}) {
  final mac = defaultTargetPlatform == TargetPlatform.macOS;
  return SingleActivator(key, control: !mac, meta: mac, shift: shift);
}

/// The keys of the commands in [groups] that can be done now.
Map<ShortcutActivator, VoidCallback> shortcutsOf(List<List<Command>> groups) {
  return {
    for (final group in groups)
      for (final command in group)
        if (command.enabled) command.shortcut: command.run,
  };
}
