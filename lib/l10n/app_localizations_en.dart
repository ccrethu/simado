// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Simado';

  @override
  String get menu => 'Menu';

  @override
  String get menuNew => 'New';

  @override
  String get menuOpen => 'Open…';

  @override
  String get menuSave => 'Save';

  @override
  String get menuSaveAs => 'Save as…';

  @override
  String get menuClose => 'Close';

  @override
  String get menuViewEdit => 'Text only';

  @override
  String get menuViewSplit => 'Text and preview';

  @override
  String get menuViewPreview => 'Preview only';

  @override
  String get menuSettings => 'Settings…';

  @override
  String get menuQuit => 'Quit';

  @override
  String get untitled => 'Untitled';

  @override
  String changedMark(String name) {
    return '$name (changed)';
  }

  @override
  String get editorHint => 'Write Markdown here…';

  @override
  String statusPosition(int line, int column) {
    return 'Line $line, column $column';
  }

  @override
  String statusWords(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count words',
      one: '1 word',
    );
    return '$_temp0';
  }

  @override
  String get unsavedTitle => 'Save the changes?';

  @override
  String unsavedBody(String name) {
    return '$name has changes that are not saved.';
  }

  @override
  String get unsavedBodyUntitled =>
      'This document has changes that are not saved.';

  @override
  String get save => 'Save';

  @override
  String get discard => 'Discard';

  @override
  String get cancel => 'Cancel';

  @override
  String get close => 'Close';

  @override
  String errorOpen(String name, String reason) {
    return 'Could not open $name: $reason';
  }

  @override
  String errorNotText(String name) {
    return '$name is not a text file in UTF-8.';
  }

  @override
  String errorSave(String reason) {
    return 'Could not save: $reason';
  }

  @override
  String get fileTypeMarkdown => 'Markdown';

  @override
  String get fileTypeAll => 'All files';

  @override
  String get defaultFileName => 'Untitled.md';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsAppearance => 'Appearance';

  @override
  String get modeSystem => 'System';

  @override
  String get modeLight => 'Light';

  @override
  String get modeDark => 'Dark';

  @override
  String get settingsTheme => 'Theme';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get languageSystem => 'As the system';

  @override
  String get menuOpenRecent => 'Open recent';

  @override
  String get menuClearRecent => 'Clear list';

  @override
  String get menuNoRecent => 'No recent files';

  @override
  String get menuNextTab => 'Next tab';

  @override
  String get menuPreviousTab => 'Previous tab';

  @override
  String tabClose(String name) {
    return 'Close $name';
  }

  @override
  String get tabCloseAll => 'Close all';

  @override
  String get tabCloseRight => 'Close to the right';

  @override
  String get tabCloseLeft => 'Close to the left';

  @override
  String get tabCloseUnsaved => 'Close unsaved';

  @override
  String errorGone(String name) {
    return '$name is not there any more.';
  }

  @override
  String tabChanged(String name) {
    return '• $name';
  }

  @override
  String get settingsGeneral => 'General';

  @override
  String get settingsText => 'Text';

  @override
  String get settingsEditor => 'Editor';

  @override
  String get settingsPreview => 'Preview';

  @override
  String get fontSans => 'Sans';

  @override
  String get fontSerif => 'Serif';

  @override
  String get fontMono => 'Mono';

  @override
  String get fontCustom => 'Other';

  @override
  String get fontNameHint => 'Name of an installed font';

  @override
  String get textSize => 'Size';

  @override
  String get textLineSpacing => 'Line spacing';

  @override
  String get textBlockSpacing => 'Paragraph spacing';

  @override
  String get settingsReset => 'Reset to defaults';

  @override
  String get menuPrint => 'Print…';

  @override
  String get menuExportPdf => 'Export as PDF…';

  @override
  String get printTitle => 'Print';

  @override
  String get exportTitle => 'Export as PDF';

  @override
  String get printContent => 'Content';

  @override
  String get printText => 'Text';

  @override
  String get printPreview => 'Preview';

  @override
  String get printPaper => 'Paper';

  @override
  String get paperA4 => 'A4';

  @override
  String get paperLetter => 'Letter';

  @override
  String get printFooter => 'File name and page numbers at the foot';

  @override
  String get printAction => 'Print';

  @override
  String get exportAction => 'Export';

  @override
  String get fileTypePdf => 'PDF';

  @override
  String errorPdf(String reason) {
    return 'Could not make the PDF: $reason';
  }

  @override
  String errorPrint(String reason) {
    return 'Could not print: $reason';
  }

  @override
  String printPage(int page, int count) {
    return 'Page $page of $count';
  }
}
