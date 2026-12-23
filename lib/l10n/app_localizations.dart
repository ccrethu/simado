import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Simado'**
  String get appTitle;

  /// No description provided for @menu.
  ///
  /// In en, this message translates to:
  /// **'Menu'**
  String get menu;

  /// No description provided for @menuNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get menuNew;

  /// No description provided for @menuOpen.
  ///
  /// In en, this message translates to:
  /// **'Open…'**
  String get menuOpen;

  /// No description provided for @menuSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get menuSave;

  /// No description provided for @menuSaveAs.
  ///
  /// In en, this message translates to:
  /// **'Save as…'**
  String get menuSaveAs;

  /// No description provided for @menuClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get menuClose;

  /// No description provided for @menuViewEdit.
  ///
  /// In en, this message translates to:
  /// **'Text only'**
  String get menuViewEdit;

  /// No description provided for @menuViewSplit.
  ///
  /// In en, this message translates to:
  /// **'Text and preview'**
  String get menuViewSplit;

  /// No description provided for @menuViewPreview.
  ///
  /// In en, this message translates to:
  /// **'Preview only'**
  String get menuViewPreview;

  /// No description provided for @menuSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings…'**
  String get menuSettings;

  /// No description provided for @menuQuit.
  ///
  /// In en, this message translates to:
  /// **'Quit'**
  String get menuQuit;

  /// No description provided for @untitled.
  ///
  /// In en, this message translates to:
  /// **'Untitled'**
  String get untitled;

  /// No description provided for @changedMark.
  ///
  /// In en, this message translates to:
  /// **'{name} (changed)'**
  String changedMark(String name);

  /// No description provided for @editorHint.
  ///
  /// In en, this message translates to:
  /// **'Write Markdown here…'**
  String get editorHint;

  /// No description provided for @statusPosition.
  ///
  /// In en, this message translates to:
  /// **'Line {line}, column {column}'**
  String statusPosition(int line, int column);

  /// No description provided for @statusWords.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 word} other{{count} words}}'**
  String statusWords(int count);

  /// No description provided for @unsavedTitle.
  ///
  /// In en, this message translates to:
  /// **'Save the changes?'**
  String get unsavedTitle;

  /// No description provided for @unsavedBody.
  ///
  /// In en, this message translates to:
  /// **'{name} has changes that are not saved.'**
  String unsavedBody(String name);

  /// No description provided for @unsavedBodyUntitled.
  ///
  /// In en, this message translates to:
  /// **'This document has changes that are not saved.'**
  String get unsavedBodyUntitled;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @discard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discard;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @errorOpen.
  ///
  /// In en, this message translates to:
  /// **'Could not open {name}: {reason}'**
  String errorOpen(String name, String reason);

  /// No description provided for @errorNotText.
  ///
  /// In en, this message translates to:
  /// **'{name} is not a text file in UTF-8.'**
  String errorNotText(String name);

  /// No description provided for @errorSave.
  ///
  /// In en, this message translates to:
  /// **'Could not save: {reason}'**
  String errorSave(String reason);

  /// No description provided for @fileTypeMarkdown.
  ///
  /// In en, this message translates to:
  /// **'Markdown'**
  String get fileTypeMarkdown;

  /// No description provided for @fileTypeAll.
  ///
  /// In en, this message translates to:
  /// **'All files'**
  String get fileTypeAll;

  /// No description provided for @defaultFileName.
  ///
  /// In en, this message translates to:
  /// **'Untitled.md'**
  String get defaultFileName;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsAppearance;

  /// No description provided for @modeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get modeSystem;

  /// No description provided for @modeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get modeLight;

  /// No description provided for @modeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get modeDark;

  /// No description provided for @settingsTheme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settingsTheme;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'As the system'**
  String get languageSystem;

  /// No description provided for @menuOpenRecent.
  ///
  /// In en, this message translates to:
  /// **'Open recent'**
  String get menuOpenRecent;

  /// No description provided for @menuClearRecent.
  ///
  /// In en, this message translates to:
  /// **'Clear list'**
  String get menuClearRecent;

  /// No description provided for @menuNoRecent.
  ///
  /// In en, this message translates to:
  /// **'No recent files'**
  String get menuNoRecent;

  /// No description provided for @menuNextTab.
  ///
  /// In en, this message translates to:
  /// **'Next tab'**
  String get menuNextTab;

  /// No description provided for @menuPreviousTab.
  ///
  /// In en, this message translates to:
  /// **'Previous tab'**
  String get menuPreviousTab;

  /// No description provided for @tabClose.
  ///
  /// In en, this message translates to:
  /// **'Close {name}'**
  String tabClose(String name);

  /// No description provided for @tabCloseAll.
  ///
  /// In en, this message translates to:
  /// **'Close all'**
  String get tabCloseAll;

  /// No description provided for @tabCloseRight.
  ///
  /// In en, this message translates to:
  /// **'Close to the right'**
  String get tabCloseRight;

  /// No description provided for @tabCloseLeft.
  ///
  /// In en, this message translates to:
  /// **'Close to the left'**
  String get tabCloseLeft;

  /// No description provided for @tabCloseUnsaved.
  ///
  /// In en, this message translates to:
  /// **'Close unsaved'**
  String get tabCloseUnsaved;

  /// No description provided for @errorGone.
  ///
  /// In en, this message translates to:
  /// **'{name} is not there any more.'**
  String errorGone(String name);

  /// A tab whose document has changes that are not saved.
  ///
  /// In en, this message translates to:
  /// **'• {name}'**
  String tabChanged(String name);

  /// No description provided for @settingsGeneral.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get settingsGeneral;

  /// No description provided for @settingsText.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get settingsText;

  /// No description provided for @settingsEditor.
  ///
  /// In en, this message translates to:
  /// **'Editor'**
  String get settingsEditor;

  /// No description provided for @settingsPreview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get settingsPreview;

  /// No description provided for @fontSans.
  ///
  /// In en, this message translates to:
  /// **'Sans'**
  String get fontSans;

  /// No description provided for @fontSerif.
  ///
  /// In en, this message translates to:
  /// **'Serif'**
  String get fontSerif;

  /// No description provided for @fontMono.
  ///
  /// In en, this message translates to:
  /// **'Mono'**
  String get fontMono;

  /// No description provided for @fontCustom.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get fontCustom;

  /// No description provided for @fontNameHint.
  ///
  /// In en, this message translates to:
  /// **'Name of an installed font'**
  String get fontNameHint;

  /// No description provided for @textSize.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get textSize;

  /// No description provided for @textLineSpacing.
  ///
  /// In en, this message translates to:
  /// **'Line spacing'**
  String get textLineSpacing;

  /// No description provided for @textBlockSpacing.
  ///
  /// In en, this message translates to:
  /// **'Paragraph spacing'**
  String get textBlockSpacing;

  /// No description provided for @settingsReset.
  ///
  /// In en, this message translates to:
  /// **'Reset to defaults'**
  String get settingsReset;

  /// No description provided for @menuPrint.
  ///
  /// In en, this message translates to:
  /// **'Print…'**
  String get menuPrint;

  /// No description provided for @menuExportPdf.
  ///
  /// In en, this message translates to:
  /// **'Export as PDF…'**
  String get menuExportPdf;

  /// No description provided for @printTitle.
  ///
  /// In en, this message translates to:
  /// **'Print'**
  String get printTitle;

  /// No description provided for @exportTitle.
  ///
  /// In en, this message translates to:
  /// **'Export as PDF'**
  String get exportTitle;

  /// No description provided for @printContent.
  ///
  /// In en, this message translates to:
  /// **'Content'**
  String get printContent;

  /// No description provided for @printText.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get printText;

  /// No description provided for @printPreview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get printPreview;

  /// No description provided for @printPaper.
  ///
  /// In en, this message translates to:
  /// **'Paper'**
  String get printPaper;

  /// No description provided for @paperA4.
  ///
  /// In en, this message translates to:
  /// **'A4'**
  String get paperA4;

  /// No description provided for @paperLetter.
  ///
  /// In en, this message translates to:
  /// **'Letter'**
  String get paperLetter;

  /// No description provided for @printFooter.
  ///
  /// In en, this message translates to:
  /// **'File name and page numbers at the foot'**
  String get printFooter;

  /// No description provided for @printAction.
  ///
  /// In en, this message translates to:
  /// **'Print'**
  String get printAction;

  /// No description provided for @exportAction.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get exportAction;

  /// No description provided for @fileTypePdf.
  ///
  /// In en, this message translates to:
  /// **'PDF'**
  String get fileTypePdf;

  /// No description provided for @errorPdf.
  ///
  /// In en, this message translates to:
  /// **'Could not make the PDF: {reason}'**
  String errorPdf(String reason);

  /// No description provided for @errorPrint.
  ///
  /// In en, this message translates to:
  /// **'Could not print: {reason}'**
  String errorPrint(String reason);

  /// No description provided for @printPage.
  ///
  /// In en, this message translates to:
  /// **'Page {page} of {count}'**
  String printPage(int page, int count);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['de', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
