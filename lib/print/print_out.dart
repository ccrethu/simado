import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

/// Sends a document called [name] to a printer: [build] gives its PDF
/// file for the paper that is chosen on the way.
typedef PrintPdf = Future<void> Function(
  String name,
  Future<Uint8List> Function(PdfPageFormat format) build,
);

/// Prints with the system's print dialog.
Future<void> systemPrint(
  String name,
  Future<Uint8List> Function(PdfPageFormat format) build,
) => Printing.layoutPdf(name: name, onLayout: build);
