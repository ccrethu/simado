import 'dart:ui';

import 'package:pdf/pdf.dart';

import '../l10n/app_localizations.dart';

/// The papers a PDF file can be made for.
enum Paper {
  a4(PdfPageFormat.a4),
  letter(PdfPageFormat.letter);

  const Paper(this.format);

  final PdfPageFormat format;

  String label(AppLocalizations l) => switch (this) {
    Paper.a4 => l.paperA4,
    Paper.letter => l.paperLetter,
  };

  /// The paper usual in the country of [locale]: Letter in North
  /// America and a few more countries, A4 in the rest of the world.
  static Paper usualIn(Locale locale) =>
      const {'US', 'CA', 'MX', 'PH', 'CL', 'CO'}.contains(locale.countryCode)
      ? Paper.letter
      : Paper.a4;
}
