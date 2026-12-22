import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:simado/print/paper.dart';
import 'package:simado/settings/settings.dart';
import 'package:simado/settings/text_look.dart';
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
    expect(notified, 3);

    final again = Settings(store);
    expect(again.themeMode, ThemeMode.dark);
    expect(again.preset.id, 'nord');
    expect(again.language, 'de');

    again.language = null;
    expect(Settings(store).language, isNull);
  });

  test('stored values that are not known fall back to the defaults', () async {
    SharedPreferences.setMockInitialValues({
      'themeMode': 'sepia',
      'theme': 'gone',
      'language': 'xx',
    });
    final settings = Settings(await SharedPreferences.getInstance());
    expect(settings.themeMode, ThemeMode.system);
    expect(settings.preset, themePresets.first);
    expect(settings.language, isNull);
  });

  test('a new installation sets the texts as before there was a choice', () {
    final settings = Settings();
    expect(settings.editorText, TextLook.editor);
    expect(settings.previewText, TextLook.preview);
    expect(settings.editorText.font, FontKind.mono);
    expect(settings.previewText.font, FontKind.sans);
  });

  test('how the texts are set is stored, each on its own', () async {
    SharedPreferences.setMockInitialValues({});
    final store = await SharedPreferences.getInstance();
    final settings = Settings(store);
    var notified = 0;
    settings.addListener(() => notified++);

    final editor = TextLook.editor.copyWith(
      font: FontKind.custom,
      fontName: 'Fira Code',
      size: 18,
    );
    final preview = TextLook.preview.copyWith(
      font: FontKind.serif,
      lineHeight: 1.8,
      blockSpacing: 20,
    );
    settings
      ..editorText = editor
      ..previewText = preview
      // The same again changes nothing.
      ..previewText = preview;
    expect(notified, 2);

    final again = Settings(store);
    expect(again.editorText, editor);
    expect(again.previewText, preview);
    expect(again.editorText.family.fontFamily, 'Fira Code');
  });

  test('stored numbers out of range are brought into it', () async {
    SharedPreferences.setMockInitialValues({
      'editorFont': 'comic',
      'editorSize': 400.0,
      'previewLineHeight': 0.2,
      'previewBlockSpacing': -5.0,
    });
    final settings = Settings(await SharedPreferences.getInstance());
    expect(settings.editorText.font, FontKind.mono);
    expect(settings.editorText.size, TextLook.sizes.max);
    expect(settings.previewText.lineHeight, TextLook.lineHeights.min);
    expect(settings.previewText.blockSpacing, 0);
    // What was not stored stays as it is without a choice.
    expect(settings.previewText.size, TextLook.preview.size);
  });

  test('a font without a name leaves the text in the app\'s font', () {
    final look = TextLook.editor.copyWith(font: FontKind.custom);
    expect(look.family.fontFamily, isNull);
    expect(look.copyWith(fontName: '  ').family.fontFamily, isNull);
    expect(look.copyWith(fontName: ' Inter ').family.fontFamily, 'Inter');
  });

  test('the paper and the foot of printed pages are kept', () async {
    SharedPreferences.setMockInitialValues({});
    final store = await SharedPreferences.getInstance();
    final settings = Settings(store);
    // No paper chosen yet: the one usual in the country is offered.
    expect(settings.paper, isNull);
    expect(settings.pageFooter, isTrue);
    expect(Paper.usualIn(const Locale('en', 'US')), Paper.letter);
    expect(Paper.usualIn(const Locale('de', 'DE')), Paper.a4);
    expect(Paper.usualIn(const Locale('en')), Paper.a4);

    settings
      ..paper = Paper.letter
      ..pageFooter = false;
    final again = Settings(store);
    expect(again.paper, Paper.letter);
    expect(again.pageFooter, isFalse);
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
