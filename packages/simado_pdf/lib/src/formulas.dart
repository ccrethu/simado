import 'dart:typed_data';

import 'package:markdown/markdown.dart' as md;
import 'package:simado_text/simado_text.dart';

/// A formula of a text: its LaTeX [source], and whether it is set off
/// ([display]) or stands in the line.
typedef Formula = ({String source, bool display});

/// A formula drawn as a picture ([png]), with its size in points and
/// how far below its top the line it stands on is.
class FormulaPicture {
  const FormulaPicture({
    required this.png,
    required this.width,
    required this.height,
    required this.baseline,
  });

  final Uint8List png;
  final double width;
  final double height;
  final double baseline;
}

/// Markdown as the PDF and the preview read it: GitHub's flavour and
/// formulas.
List<md.Node> parseMarkdown(String text) => md.Document(
  extensionSet: md.ExtensionSet.gitHubFlavored,
  blockSyntaxes: const [MathBlockSyntax()],
  inlineSyntaxes: [MathInlineSyntax()],
  encodeHtml: false,
).parse(text);

/// Whether [element] is a formula, and which.
Formula? formulaOf(md.Element element) => switch (element.tag) {
  MathBlockSyntax.tag => (source: element.textContent.trim(), display: true),
  MathInlineSyntax.tag => (
    source: element.textContent,
    display: element.attributes[MathInlineSyntax.styleAttribute] == 'display',
  ),
  _ => null,
};

/// All formulas of the Markdown [text], each once.
Set<Formula> formulasOf(String text) {
  final found = <Formula>{};
  void visit(List<md.Node> nodes) {
    for (final node in nodes) {
      if (node is! md.Element) continue;
      final formula = formulaOf(node);
      if (formula != null) {
        if (formula.source.isNotEmpty) found.add(formula);
      } else {
        visit(node.children ?? const []);
      }
    }
  }

  visit(parseMarkdown(text));
  return found;
}
