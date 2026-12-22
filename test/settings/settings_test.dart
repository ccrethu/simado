import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:simado/settings/settings.dart';
import 'package:simado/theme/themes.dart';

/// How far apart two colours are for the eye (WCAG contrast, 1 to 21).
double contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return ((la > lb ? la : lb) + 0.05) / ((la > lb ? lb : la) + 0.05);
}

void main() {
  test('a new installation follows the system and uses the first theme', () {
    final settings = Settings();
    expect(settings.themeMode, ThemeMode.system);
    expect(settings.preset, themePresets.first);
    expect(settings.language, isNull);
  });

  test('changes are stored and read again at the next start', () async {
    SharedPreferences.setMockInitialValues({});
    final store = await SharedPreferences.getInstance();
    final settings = Settings(store);
    var notified = 0;
    settings.addListener(() => notified++);

    settings.themeMode = ThemeMode.dark;
    settings.preset = presetById('nord');
    settings.language = 'de';
    settings.tabsPosition = TabsPosition.bottom;
    expect(notified, 4);

    final again = Settings(store);
    expect(again.themeMode, ThemeMode.dark);
    expect(again.preset.id, 'nord');
    expect(again.language, 'de');
    expect(again.tabsPosition, TabsPosition.bottom);

    again.language = null;
    expect(Settings(store).language, isNull);
  });

  test('stored values that are not known fall back to the defaults', () async {
    SharedPreferences.setMockInitialValues({
      'themeMode': 'sepia',
      'theme': 'gone',
      'language': 'xx',
      'tabsPosition': 'left',
    });
    final settings = Settings(await SharedPreferences.getInstance());
    expect(settings.themeMode, ThemeMode.system);
    expect(settings.preset, themePresets.first);
    expect(settings.language, isNull);
    expect(settings.tabsPosition, TabsPosition.top);
  });

  test('theme ids are unique', () {
    final ids = themePresets.map((preset) => preset.id).toSet();
    expect(ids.length, themePresets.length);
  });

  for (final preset in themePresets) {
    for (final brightness in Brightness.values) {
      test('${preset.name} ${brightness.name} is readable', () {
        final scheme = buildTheme(preset, brightness).colorScheme;
        expect(scheme.brightness, brightness);
        expect(
          contrast(scheme.onSurface, scheme.surface),
          greaterThanOrEqualTo(4.5),
          reason: 'text on the background',
        );
        expect(
          contrast(scheme.onSurface, scheme.surfaceContainerHighest),
          greaterThanOrEqualTo(4.5),
          reason: 'text on panels and code',
        );
        expect(
          contrast(scheme.onSurfaceVariant, scheme.surface),
          greaterThanOrEqualTo(3),
          reason: 'muted text on the background',
        );
        expect(
          contrast(scheme.primary, scheme.surface),
          greaterThanOrEqualTo(3),
          reason: 'links on the background',
        );
        expect(
          contrast(scheme.onPrimary, scheme.primary),
          greaterThanOrEqualTo(3),
          reason: 'text on buttons',
        );
        expect(
          contrast(scheme.onSecondaryContainer, scheme.secondaryContainer),
          greaterThanOrEqualTo(4.5),
          reason: 'text on the selected entry',
        );
      });
    }
  }
}
