import 'package:material_ui/material_ui.dart';

import '../texts/l10n_context.dart';
import '../theme/themes.dart';
import 'settings.dart';
import 'settings_parts.dart';
import 'text_settings.dart';
import 'theme_tile.dart';

/// Opens the settings. Every choice applies at once, so the window behind
/// shows what it looks like.
Future<void> showSettingsDialog(BuildContext context, Settings settings) {
  return showDialog<void>(
    context: context,
    builder: (context) => SettingsDialog(settings: settings),
  );
}

/// The settings on two pages: what the app looks like and speaks, and how
/// the texts are set.
class SettingsDialog extends StatelessWidget {
  const SettingsDialog({super.key, required this.settings});

  final Settings settings;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return DefaultTabController(
      length: 2,
      child: AlertDialog(
        title: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            Text(l.settingsTitle, textAlign: TextAlign.center),
            TabBar(
              tabs: [
                Tab(text: l.settingsGeneral, height: 36),
                Tab(text: l.settingsText, height: 36),
              ],
            ),
          ],
        ),
        contentPadding: const EdgeInsets.fromLTRB(32, 20, 32, 8),
        content: SizedBox(
          width: 460,
          // Both pages in the same height, so the window does not jump.
          height: 470,
          child: ListenableBuilder(
            listenable: settings,
            builder: (context, _) => TabBarView(
              children: [
                _Page(child: _General(settings: settings)),
                _Page(child: TextSettings(settings: settings)),
              ],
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
      ),
    );
  }
}

/// A page of the settings: it scrolls when the window is too low for it.
class _Page extends StatelessWidget {
  const _Page({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(child: child);
}

/// Light or dark, the theme and the language.
class _General extends StatelessWidget {
  const _General({required this.settings});

  final Settings settings;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final brightness = Theme.of(context).brightness;
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 24,
      children: [
        SettingsSection(
          title: l.settingsAppearance,
          child: Choice<ThemeMode>(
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
        SettingsSection(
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
        SettingsSection(
          title: l.settingsLanguage,
          // The empty code stands for the system's language.
          child: Choice<String>(
            options: {'': l.languageSystem, ...languages},
            selected: settings.language ?? '',
            onSelected: (code) =>
                settings.language = code.isEmpty ? null : code,
          ),
        ),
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
