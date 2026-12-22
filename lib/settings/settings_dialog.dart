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
      title: Text(l.settingsTitle, textAlign: TextAlign.center),
      contentPadding: const EdgeInsets.fromLTRB(32, 20, 32, 8),
      content: SizedBox(
        width: 460,
        child: ListenableBuilder(
          listenable: settings,
          builder: (context, _) => SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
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
                  child: _Grid(
                    columns: 3,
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
      actionsAlignment: MainAxisAlignment.center,
      actionsPadding: const EdgeInsets.fromLTRB(32, 12, 32, 24),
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

/// A part of the settings: its title, centred, above what is set there,
/// which takes the full width. So all parts have the same edges.
class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        Text(
          title,
          textAlign: TextAlign.center,
          style: theme.textTheme.labelLarge!.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        child,
      ],
    );
  }
}

/// [children] in rows of [columns], all of the same width; a last row
/// that is not full stays in the middle.
class _Grid extends StatelessWidget {
  const _Grid({required this.columns, required this.children});

  static const _gap = 8.0;

  final int columns;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - _gap * (columns - 1)) / columns;
        return Wrap(
          alignment: WrapAlignment.center,
          spacing: _gap,
          runSpacing: _gap,
          children: [
            for (final child in children)
              // A hair less, so that rounding never breaks a row early.
              SizedBox(width: width.floorToDouble(), child: child),
          ],
        );
      },
    );
  }
}

/// One of a few [options] (value and its label), all visible side by side
/// over the full width.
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
      // All options share the full width evenly.
      expandedInsets: EdgeInsets.zero,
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
