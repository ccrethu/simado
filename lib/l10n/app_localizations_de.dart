// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'Simado';

  @override
  String get menu => 'Menü';

  @override
  String get menuNew => 'Neu';

  @override
  String get menuOpen => 'Öffnen…';

  @override
  String get menuSave => 'Speichern';

  @override
  String get menuSaveAs => 'Speichern unter…';

  @override
  String get menuClose => 'Schließen';

  @override
  String get menuViewEdit => 'Nur Text';

  @override
  String get menuViewSplit => 'Text und Vorschau';

  @override
  String get menuViewPreview => 'Nur Vorschau';

  @override
  String get menuSettings => 'Einstellungen…';

  @override
  String get menuQuit => 'Beenden';

  @override
  String get untitled => 'Unbenannt';

  @override
  String changedMark(String name) {
    return '$name (geändert)';
  }

  @override
  String get editorHint => 'Hier Markdown schreiben…';

  @override
  String statusPosition(int line, int column) {
    return 'Zeile $line, Spalte $column';
  }

  @override
  String statusWords(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Wörter',
      one: '1 Wort',
    );
    return '$_temp0';
  }

  @override
  String get unsavedTitle => 'Änderungen speichern?';

  @override
  String unsavedBody(String name) {
    return '$name hat Änderungen, die nicht gespeichert sind.';
  }

  @override
  String get unsavedBodyUntitled =>
      'Dieses Dokument hat Änderungen, die nicht gespeichert sind.';

  @override
  String get save => 'Speichern';

  @override
  String get discard => 'Verwerfen';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get close => 'Schließen';

  @override
  String errorOpen(String name, String reason) {
    return '$name konnte nicht geöffnet werden: $reason';
  }

  @override
  String errorNotText(String name) {
    return '$name ist keine Textdatei in UTF-8.';
  }

  @override
  String errorSave(String reason) {
    return 'Speichern nicht möglich: $reason';
  }

  @override
  String get fileTypeMarkdown => 'Markdown';

  @override
  String get fileTypeAll => 'Alle Dateien';

  @override
  String get defaultFileName => 'Unbenannt.md';

  @override
  String get settingsTitle => 'Einstellungen';

  @override
  String get settingsAppearance => 'Erscheinungsbild';

  @override
  String get modeSystem => 'System';

  @override
  String get modeLight => 'Hell';

  @override
  String get modeDark => 'Dunkel';

  @override
  String get settingsTheme => 'Farbschema';

  @override
  String get settingsLanguage => 'Sprache';

  @override
  String get languageSystem => 'Wie das System';

  @override
  String get menuOpenRecent => 'Zuletzt geöffnet';

  @override
  String get menuClearRecent => 'Liste leeren';

  @override
  String get menuNoRecent => 'Keine zuletzt geöffneten Dateien';

  @override
  String get menuNextTab => 'Nächster Tab';

  @override
  String get menuPreviousTab => 'Vorheriger Tab';

  @override
  String tabClose(String name) {
    return '$name schließen';
  }

  @override
  String get tabCloseAll => 'Alle schließen';

  @override
  String get tabCloseRight => 'Rechts davon schließen';

  @override
  String get tabCloseLeft => 'Links davon schließen';

  @override
  String get tabCloseUnsaved => 'Ungespeicherte schließen';

  @override
  String errorGone(String name) {
    return '$name gibt es nicht mehr.';
  }

  @override
  String tabChanged(String name) {
    return '• $name';
  }

  @override
  String get settingsGeneral => 'Allgemein';

  @override
  String get settingsText => 'Text';

  @override
  String get settingsEditor => 'Editor';

  @override
  String get settingsPreview => 'Vorschau';

  @override
  String get fontSans => 'Sans';

  @override
  String get fontSerif => 'Serif';

  @override
  String get fontMono => 'Mono';

  @override
  String get fontCustom => 'Andere';

  @override
  String get fontNameHint => 'Name einer installierten Schrift';

  @override
  String get textSize => 'Größe';

  @override
  String get textLineSpacing => 'Zeilenabstand';

  @override
  String get textBlockSpacing => 'Absatzabstand';

  @override
  String get settingsReset => 'Auf Standard zurücksetzen';

  @override
  String get menuPrint => 'Drucken…';

  @override
  String get menuExportPdf => 'Als PDF exportieren…';

  @override
  String get printTitle => 'Drucken';

  @override
  String get exportTitle => 'Als PDF exportieren';

  @override
  String get printContent => 'Inhalt';

  @override
  String get printText => 'Text';

  @override
  String get printPreview => 'Vorschau';

  @override
  String get printPaper => 'Papier';

  @override
  String get paperA4 => 'A4';

  @override
  String get paperLetter => 'Letter';

  @override
  String get printFooter => 'Dateiname und Seitenzahlen am Seitenende';

  @override
  String get printAction => 'Drucken';

  @override
  String get exportAction => 'Exportieren';

  @override
  String get fileTypePdf => 'PDF';

  @override
  String errorPdf(String reason) {
    return 'Das PDF konnte nicht erstellt werden: $reason';
  }

  @override
  String errorPrint(String reason) {
    return 'Drucken nicht möglich: $reason';
  }

  @override
  String printPage(int page, int count) {
    return 'Seite $page von $count';
  }
}
