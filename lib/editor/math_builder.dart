import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:markdown/markdown.dart' as md;
import 'package:material_ui/material_ui.dart';
import 'package:simado_text/simado_text.dart';

import '../theme/monospace.dart';

/// Draws the formulas the Markdown parser found ([MathInlineSyntax],
/// [MathBlockSyntax]). A formula that is wider than the page scrolls
/// sideways; one with a mistake is shown as its source in the colour for
/// errors, with what is wrong as its tooltip.
class MathBuilder extends MarkdownElementBuilder {
  MathBuilder({
    required this.style,
    required this.errorColor,
    this.block = false,
  });

  /// The text style around the formula: its size and colour.
  final TextStyle style;
  final Color errorColor;

  /// Whether this draws formulas that stand on their own, in the middle
  /// of the page, and not those inside a line.
  final bool block;

  @override
  bool isBlockElement() => block;

  @override
  Widget? visitElementAfterWithContext(
    BuildContext context,
    md.Element element,
    TextStyle? preferredStyle,
    TextStyle? parentStyle,
  ) {
    final source = element.textContent;
    if (source.isEmpty) return const SizedBox.shrink();
    final display =
        block ||
        element.attributes[MathInlineSyntax.styleAttribute] == 'display';
    final formula = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Math.tex(
        source,
        textStyle: style,
        mathStyle: display ? MathStyle.display : MathStyle.text,
        onErrorFallback: (error) => Tooltip(
          message: error.message,
          child: Text(
            source,
            style: style.merge(monospace).copyWith(color: errorColor),
          ),
        ),
      ),
    );
    if (!block) return formula;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Center(child: formula),
    );
  }
}
