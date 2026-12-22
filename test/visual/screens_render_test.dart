// Draws the app's screens into pictures to look at (build/screen_renders):
//   flutter test test/visual/screens_render_test.dart --dart-define=RENDER_SCREENS=true
// Without the define nothing runs. The fonts come from the Flutter SDK
// (path below), which is why this is no check for CI.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show ImageByteFormat;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart' show FontLoader;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:simado/editor/recent_files.dart';
import 'package:simado/settings/settings.dart';
import 'package:simado/theme/themes.dart';

import '../support.dart';

const _render = bool.fromEnvironment('RENDER_SCREENS');
const _fonts =
    '/home/rt/devel/flutter/sdk/flutter/bin/cache/artifacts/material_fonts';
const _out = 'build/screen_renders';

const _sample = '''
# Community garden

Notes for the **spring meeting**, see the [plan](https://example.org).

## To do

- [x] Order the raised beds
- [ ] Ask about the *water connection*

> Bring gloves.

| Bed | Plants   |
| --- | -------- |
| 1   | Tomatoes |

```
simado notes.md
```
''';

Future<void> _shot(WidgetTester tester, String name) async {
  final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
  final size = tester.view.physicalSize;
  await tester.runAsync(() async {
    final image = await layer.toImage(Offset.zero & size);
    final png = await image.toByteData(format: ImageByteFormat.png);
    final out = File('$_out/$name.png');
    await out.parent.create(recursive: true);
    await out.writeAsBytes(png!.buffer.asUint8List());
  });
}

Future<Settings> _open(
  WidgetTester tester, {
  Settings? settings,
  RecentFiles? recent,
}) async {
  tester.view
    ..physicalSize = const Size(1100, 720)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final chosen = settings ?? Settings();
  await tester.pumpWidget(testApp(settings: chosen, recent: recent));
  await typeText(tester, _sample);
  return chosen;
}

void main() {
  setUpAll(() async {
    if (!_render) return;
    for (final (family, files) in [
      (
        'Roboto',
        ['Roboto-Regular.ttf', 'Roboto-Medium.ttf', 'Roboto-Bold.ttf'],
      ),
      // A font of this computer; without it the text is drawn as blocks.
      ('monospace', ['/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf']),
      ('MaterialIcons', ['MaterialIcons-Regular.otf']),
    ]) {
      final loader = FontLoader(family);
      for (final f in files) {
        final file = File(f.startsWith('/') ? f : '$_fonts/$f');
        if (!file.existsSync()) continue;
        loader.addFont(
          Future.value(ByteData.sublistView(file.readAsBytesSync())),
        );
      }
      await loader.load();
    }
    // The pictures without the "debug" ribbon of a test build.
    WidgetsApp.debugAllowBannerOverride = false;
  });

  testWidgets('the window, its menu and the recent files', skip: !_render, (
    tester,
  ) async {
    final recent = RecentFiles()
      ..add('/home/anna/garden/budget.md')
      ..add('/home/anna/garden/meeting-notes.md');
    final settings = await _open(tester, recent: recent);
    await chooseFromMenu(tester, 'New');
    await typeText(tester, 'A second document.');
    await _shot(tester, 'window');
    await openMenu(tester);
    await _shot(tester, 'menu');
    await tester.tap(find.text('Open recent'));
    await tester.pumpAndSettle();
    await _shot(tester, 'menu_recent');
    await tester.tapAt(const Offset(10, 300));
    await tester.pumpAndSettle();
    settings.tabsPosition = TabsPosition.bottom;
    await tester.pumpAndSettle();
    await _shot(tester, 'window_tabs_bottom');
    await openMenu(tester);
    await _shot(tester, 'menu_tabs_bottom');
  });

  testWidgets('the settings, light and in German and dark', skip: !_render, (
    tester,
  ) async {
    final settings = await _open(tester);
    await chooseFromMenu(tester, 'Settings…');
    await _shot(tester, 'settings');

    settings
      ..language = 'de'
      ..themeMode = ThemeMode.dark
      ..preset = presetById('solarized');
    await tester.pumpAndSettle();
    await _shot(tester, 'settings_de_dark_solarized');
  });

  for (final preset in themePresets) {
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      testWidgets('${preset.name} ${mode.name}', skip: !_render, (
        tester,
      ) async {
        await _open(
          tester,
          settings: Settings()
            ..preset = preset
            ..themeMode = mode,
        );
        await tester.pumpAndSettle();
        await _shot(tester, 'theme_${preset.id}_${mode.name}');
      });
    }
  }
}
