import 'package:material_ui/material_ui.dart';

import '../texts/l10n_context.dart';
import '../theme/themes.dart';
import 'settings.dart';
import 'theme_tile.dart';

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
    final l = context.l10n;
    final brightness = Theme.of(context).brightness;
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
              spacing: 24,
              children: [
                _Section(
                  title: l.settingsAppearance,
                  child: _Choice<ThemeMode>(
                    options: {
                      ThemeMode.system: l.modeSystem,
                      ThemeMode.light: l.modeLight,
                      ThemeMode.dark: l.modeDark,
                    },
                    icons: const {
                      ThemeMode.system: Icons.brightness_auto_outlined,
                      ThemeMode.light: Icons.light_mode_outlined,
                      ThemeMode.dark: Icons.dark_mode_outlined,
                    },
                    selected: settings.themeMode,
                    onSelected: (mode) => settings.themeMode = mode,
                  ),
                ),
                _Section(
                  title: l.settingsTheme,
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final preset in themePresets)
                        ThemeTile(
                          key: Key('theme-${preset.id}'),
                          preset: preset,
                          brightness: brightness,
                          selected: preset.id == settings.preset.id,
                          onTap: () => settings.preset = preset,
                        ),
                    ],
                  ),
                ),
                _Section(
                  title: l.settingsTabs,
                  child: _Choice<TabsPosition>(
                    options: {
                      TabsPosition.top: l.tabsTop,
                      TabsPosition.bottom: l.tabsBottom,
                    },
                    icons: const {
                      TabsPosition.top: Icons.vertical_align_top,
                      TabsPosition.bottom: Icons.vertical_align_bottom,
                    },
                    selected: settings.tabsPosition,
                    onSelected: (place) => settings.tabsPosition = place,
                  ),
                ),
                _Section(
                  title: l.settingsLanguage,
                  // The empty code stands for the system's language.
                  child: _Choice<String>(
                    options: {'': l.languageSystem, ...languages},
                    selected: settings.language ?? '',
                    onSelected: (code) =>
                        settings.language = code.isEmpty ? null : code,
                  ),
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

/// A part of the settings: its title above what is set there.
class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleSmall),
        child,
      ],
    );
  }
}

/// One of a few [options] (value and its label), all visible side by side.
class _Choice<T> extends StatelessWidget {
  const _Choice({
    required this.options,
    required this.selected,
    required this.onSelected,
    this.icons = const {},
  });

  final Map<T, String> options;
  final Map<T, IconData> icons;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<T>(
      showSelectedIcon: false,
      segments: [
        for (final MapEntry(:key, :value) in options.entries)
          ButtonSegment(
            value: key,
            icon: icons.containsKey(key) ? Icon(icons[key]) : null,
            label: Text(value),
          ),
      ],
      selected: {selected},
      onSelectionChanged: (selection) => onSelected(selection.single),
    );
  }
}
