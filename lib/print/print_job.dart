import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:path/path.dart' as p;
import 'package:pdf/pdf.dart';
import 'package:simado_pdf/simado_pdf.dart';

import '../settings/settings.dart';
import '../settings/text_look.dart';
import '../texts/l10n_context.dart';
import 'formula_pictures.dart';
import 'print_fonts.dart';

/// What of a document goes on paper: the text as it is written, or its
/// formatted page.
enum PrintContent { text, preview }

/// A document made ready for paper: its PDF file can be had for any
/// paper, as often as a print dialog asks for it.
class PrintJob {
  PrintJob._({
    required this.name,
    required this._text,
    required this._content,
    required this._look,
    required this._footer,
    required this._formulas,
    required this._folder,
  });

  /// Reads the fonts and, for the formatted page, draws the formulas of
  /// [text]. [name] is the document's, for the foot of the pages;
  /// pictures are read from [folder].
  static Future<PrintJob> prepare(
    BuildContext context, {
    required String text,
    required String name,
    required String? folder,
    required PrintContent content,
    required Settings settings,
  }) async {
    final l = context.l10n;
    final preview = content == PrintContent.preview;
    final fonts = await PrintFonts.load();
    if (!context.mounted) throw StateError('The window is gone.');
    return PrintJob._(
      name: name,
      text: text,
      content: content,
      look: preview
          ? fonts.lookFor(settings.previewText, fallback: FontKind.sans)
          : fonts.lookFor(settings.editorText, fallback: FontKind.mono),
      footer: settings.pageFooter
          ? PdfFooter(name: name, pages: l.printPage)
          : null,
      formulas: preview
          ? await drawFormulas(
              context,
              formulasOf(text),
              size: settings.previewText.size,
            )
          : const {},
      folder: folder,
    );
  }

  final String name;
  final String _text;
  final PrintContent _content;
  final PdfLook _look;
  final PdfFooter? _footer;
  final Map<Formula, FormulaPicture> _formulas;
  final String? _folder;

  /// The PDF file for paper of [format].
  Future<Uint8List> pdf(PdfPageFormat format) {
    final pages = PdfPages(format: format, look: _look, footer: _footer);
    return switch (_content) {
      PrintContent.text => textPdf(_text, pages),
      PrintContent.preview => markdownPdf(
        _text,
        pages,
        formulas: _formulas,
        picture: _picture,
      ),
    };
  }

  /// A picture of the text that is a file, beside the document or with
  /// its full path. Pictures of the web are not fetched.
  Uint8List? _picture(String source) {
    final uri = Uri.tryParse(source);
    if (uri == null || (uri.hasScheme && uri.scheme != 'file')) return null;
    try {
      final path = uri.hasScheme ? uri.toFilePath() : Uri.decodeFull(uri.path);
      final folder = _folder;
      if (folder == null && !p.isAbsolute(path)) return null;
      final file = File(folder == null ? path : p.join(folder, path));
      return file.existsSync() ? file.readAsBytesSync() : null;
    } on Object {
      return null;
    }
  }
}
