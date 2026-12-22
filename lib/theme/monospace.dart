import 'package:flutter/widgets.dart';

/// Text in fixed width, by the fonts the systems have: for the editor and
/// for code in the preview.
const monospace = TextStyle(
  fontFamily: 'monospace',
  fontFamilyFallback: ['Consolas', 'Menlo', 'DejaVu Sans Mono', 'Courier New'],
);
