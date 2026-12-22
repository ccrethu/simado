import 'package:material_ui/material_ui.dart';

import 'l10n/app_localizations.dart';
import 'settings.dart';
import 'themes.dart';

/// Opens the settings. Every choice applies at once, so the window behind
/// shows what it looks like.
Future<void> showSettingsDialog(BuildContext context, Settings settings) {
  return showDialog<void>(
    context: context,
    builder: (context) => SettingsDialog(settings: settings),
  );
}

class SettingsDialog extends StatelessWidget {
  const SettingsDialog({super.key, required this.settings});

  final Settings settings;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final heading = theme.textTheme.titleSmall!;
    return AlertDialog(
      title: Text(l.settingsTitle),
      content: SizedBox(
        width: 480,
        child: ListenableBuilder(
          listenable: settings,
          builder: (context, _) => SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.settingsAppearance, style: heading),
                const SizedBox(height: 8),
                SegmentedButton<ThemeMode>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(
                      value: ThemeMode.system,
                      icon: const Icon(Icons.brightness_auto_outlined),
                      label: Text(l.modeSystem),
                    ),
                    ButtonSegment(
                      value: ThemeMode.light,
                      icon: const Icon(Icons.light_mode_outlined),
                      label: Text(l.modeLight),
                    ),
                    ButtonSegment(
                      value: ThemeMode.dark,
                      icon: const Icon(Icons.dark_mode_outlined),
                      label: Text(l.modeDark),
                    ),
                  ],
                  selected: {settings.themeMode},
                  onSelectionChanged: (selected) =>
                      settings.themeMode = selected.single,
                ),
                const SizedBox(height: 24),
                Text(l.settingsTheme, style: heading),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final preset in themePresets)
                      _ThemeTile(
                        preset: preset,
                        brightness: theme.brightness,
                        selected: preset.id == settings.preset.id,
                        onTap: () => settings.preset = preset,
                      ),
                  ],
                ),
                const SizedBox(height: 24),
                Text(l.settingsLanguage, style: heading),
                const SizedBox(height: 8),
                SegmentedButton<String>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(value: '', label: Text(l.languageSystem)),
                    for (final MapEntry(:key, :value) in languages.entries)
                      ButtonSegment(value: key, label: Text(value)),
                  ],
                  selected: {settings.language ?? ''},
                  onSelectionChanged: (selected) => settings.language =
                      selected.single.isEmpty ? null : selected.single,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        FilledButton(
          autofocus: true,
          onPressed: () => Navigator.pop(context),
          child: Text(l.close),
        ),
      ],
    );
  }
}

/// One theme to choose: a small sample in its colours with its name.
class _ThemeTile extends StatelessWidget {
  const _ThemeTile({
    required this.preset,
    required this.brightness,
    required this.selected,
    required this.onTap,
  });

  final ThemePreset preset;

  /// The sample shows the form that is in use now.
  final Brightness brightness;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = buildTheme(preset, brightness).colorScheme;
    final frame = Theme.of(context).colorScheme;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(8),
      side: BorderSide(
        color: selected ? frame.primary : frame.outlineVariant,
        width: selected ? 2 : 1,
      ),
    );
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        key: Key('theme-${preset.id}'),
        color: colors.surface,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 112,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'Aa',
                        style: TextStyle(
                          color: colors.onSurface,
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      for (final color in [
                        colors.primary,
                        colors.onSurfaceVariant,
                        colors.surfaceContainerHighest,
                      ])
                        Container(
                          width: 12,
                          height: 12,
                          margin: const EdgeInsets.only(left: 4),
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                            border: Border.all(color: colors.outlineVariant),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    preset.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: colors.onSurface, fontSize: 13),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
