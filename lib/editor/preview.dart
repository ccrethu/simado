import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:markdown/markdown.dart' as md;
import 'package:material_ui/material_ui.dart';
import 'package:simado_text/simado_text.dart';
import 'package:url_launcher/url_launcher.dart';

import '../settings/text_look.dart';
import '../theme/fonts.dart';
import 'document.dart';
import 'math_builder.dart';
import 'scroll_sync.dart';

/// The preview of [document], following its text a moment after the last
/// key, so that typing is not held up by formatting the page.
class LivePreview extends StatefulWidget {
  const LivePreview({
    super.key,
    required this.document,
    required this.sync,
    this.look = TextLook.preview,
  });

  final Document document;
  final TextLook look;
  final ScrollSync sync;

  @override
  State<LivePreview> createState() => _LivePreviewState();
}

class _LivePreviewState extends State<LivePreview> {
  static const _delay = Duration(milliseconds: 200);

  late String _text;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _follow(widget.document);
  }

  @override
  void didUpdateWidget(LivePreview old) {
    super.didUpdateWidget(old);
    if (old.document != widget.document) {
      old.document.text.removeListener(_changed);
      _follow(widget.document);
    }
  }

  void _follow(Document document) {
    _timer?.cancel();
    _text = document.text.text;
    document.text.addListener(_changed);
  }

  void _changed() {
    if (widget.document.text.text == _text) return;
    _timer?.cancel();
    _timer = Timer(_delay, () {
      setState(() => _text = widget.document.text.text);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    widget.document.text.removeListener(_changed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Preview(
      text: _text,
      folder: widget.document.folder,
      sync: widget.sync,
      look: widget.look,
    );
  }
}

/// The Markdown [text] as a formatted page.
///
/// The text is shown block by block (heading, paragraph, list, table…),
/// so that the place of every block is known: [sync] uses it to keep the
/// page where the text field is.
class Preview extends StatefulWidget {
  const Preview({
    super.key,
    required this.text,
    this.folder,
    this.sync,
    this.look = TextLook.preview,
  });

  final String text;

  /// The folder of the file: pictures with a relative path are read from
  /// here.
  final String? folder;

  final ScrollSync? sync;

  /// Font, size, line height and the room between the paragraphs.
  final TextLook look;

  /// The room around the page.
  static const padding = 24.0;

  @override
  State<Preview> createState() => _PreviewState();
}

class _PreviewState extends State<Preview> {
  /// What the page knows beyond plain Markdown: formulas, as blocks
  /// between lines of "$$" and inside a line. The blocks are cut with
  /// the same rules as they are drawn with.
  static const List<md.BlockSyntax> _blockSyntaxes = [MathBlockSyntax()];
  static final List<md.InlineSyntax> _inlineSyntaxes = [MathInlineSyntax()];

  static MarkdownBlocks _split(String text) =>
      MarkdownBlocks.split(text, blockSyntaxes: _blockSyntaxes);

  final _scroll = ScrollController();
  final _column = GlobalKey();
  late MarkdownBlocks _blocks;

  @override
  void initState() {
    super.initState();
    _blocks = _split(widget.text);
    widget.sync?.setPreview(_scroll);
    _measureAfterLayout();
  }

  @override
  void didUpdateWidget(Preview old) {
    super.didUpdateWidget(old);
    if (old.text != widget.text) {
      _blocks = _split(widget.text);
    }
    if (!identical(old.sync, widget.sync)) {
      old.sync?.removePreview(_scroll);
      widget.sync?.setPreview(_scroll);
    }
    _measureAfterLayout();
  }

  @override
  void dispose() {
    widget.sync?.removePreview(_scroll);
    _scroll.dispose();
    super.dispose();
  }

  void _measureAfterLayout() {
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
  }

  /// Tells [Preview.sync] where the blocks are now: the height of each
  /// in the page, and the page's end for the end of the text.
  void _measure() {
    final sync = widget.sync;
    final column = _column.currentContext?.findRenderObject();
    if (sync == null || !mounted || column is! RenderFlex) return;
    final tops = <double>[];
    for (
      var child = column.firstChild;
      child != null;
      child = column.childAfter(child)
    ) {
      tops.add((child.parentData! as FlexParentData).offset.dy);
    }
    final blocks = _blocks.blocks;
    if (tops.length != blocks.length) return;
    sync.setBlocks(
      [for (final block in blocks) block.startLine, _blocks.lineCount],
      [...tops, column.size.height],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final styles = _styles(theme, widget.look);
    final errors = theme.colorScheme.error;
    return LayoutBuilder(
      builder: (context, constraints) {
        // The same block twice (two equal lines) needs two keys: each is
        // counted.
        final seen = <String, int>{};
        // Another width breaks the lines anew: the blocks move.
        _measureAfterLayout();
        return SingleChildScrollView(
          controller: _scroll,
          padding: const EdgeInsets.all(Preview.padding),
          child: SelectionArea(
            child: NotificationListener<SizeChangedLayoutNotification>(
              // A picture that arrives later makes its block taller.
              onNotification: (_) {
                _measureAfterLayout();
                return false;
              },
              child: SizeChangedLayoutNotifier(
                child: Column(
                  key: _column,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: styles.blockSpacing!,
                  children: [
                    for (final block in _blocks.blocks)
                      MarkdownBody(
                        key: ValueKey((
                          block.text,
                          seen.update(
                            block.text,
                            (count) => count + 1,
                            ifAbsent: () => 0,
                          ),
                        )),
                        data: _blocks.sourceOf(block),
                        imageDirectory: widget.folder,
                        blockSyntaxes: _blockSyntaxes,
                        inlineSyntaxes: _inlineSyntaxes,
                        builders: {
                          MathInlineSyntax.tag: MathBuilder(
                            style: styles.p!,
                            errorColor: errors,
                          ),
                          MathBlockSyntax.tag: MathBuilder(
                            style: styles.p!,
                            errorColor: errors,
                            block: true,
                          ),
                        },
                        // All styles are given here: the package would
                        // take the rest from the theme of Flutter's
                        // former Material library, which this app does
                        // not use.
                        styleSheet: styles,
                        onTapLink: (text, href, title) => _open(href),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  static Future<void> _open(String? href) async {
    final uri = href == null ? null : Uri.tryParse(href);
    if (uri == null || !uri.hasScheme) return;
    // Web and mail addresses only, not whatever a document names.
    if (!const {'http', 'https', 'mailto'}.contains(uri.scheme)) return;
    try {
      await launchUrl(uri);
    } on Exception {
      // No program for it: nothing opens.
    }
  }

  static MarkdownStyleSheet _styles(ThemeData theme, TextLook look) {
    final colors = theme.colorScheme;
    final family = look.family;
    // The headings keep their steps: all sizes grow with the text's.
    final text = theme.textTheme.apply(
      bodyColor: colors.onSurface,
      displayColor: colors.onSurface,
      fontFamily: family.fontFamily,
      fontFamilyFallback: family.fontFamilyFallback,
      fontSizeFactor: look.size / theme.textTheme.bodyLarge!.fontSize!,
    );
    final body = text.bodyLarge!.copyWith(height: look.lineHeight);
    final line = BorderSide(color: colors.outlineVariant);
    const headingPadding = EdgeInsets.only(top: 12, bottom: 4);
    return MarkdownStyleSheet(
      a: TextStyle(
        color: colors.primary,
        decoration: TextDecoration.underline,
        decorationColor: colors.primary,
      ),
      p: body,
      pPadding: EdgeInsets.zero,
      code: body
          .merge(monospace)
          .copyWith(
            fontSize: body.fontSize! * 0.9,
            backgroundColor: colors.surfaceContainerHighest,
          ),
      h1: text.headlineMedium!.copyWith(fontWeight: FontWeight.w600),
      h1Padding: headingPadding,
      h2: text.headlineSmall!.copyWith(fontWeight: FontWeight.w600),
      h2Padding: headingPadding,
      h3: text.titleLarge!.copyWith(fontWeight: FontWeight.w600),
      h3Padding: headingPadding,
      h4: text.titleMedium!.copyWith(fontWeight: FontWeight.w600),
      h4Padding: headingPadding,
      h5: text.titleSmall!.copyWith(fontWeight: FontWeight.w600),
      h5Padding: headingPadding,
      h6: text.titleSmall!.copyWith(color: colors.onSurfaceVariant),
      h6Padding: headingPadding,
      em: const TextStyle(fontStyle: FontStyle.italic),
      strong: const TextStyle(fontWeight: FontWeight.bold),
      del: const TextStyle(decoration: TextDecoration.lineThrough),
      blockquote: body.copyWith(color: colors.onSurfaceVariant),
      img: body,
      checkbox: body.copyWith(color: colors.primary),
      blockSpacing: look.blockSpacing,
      listIndent: 28,
      listBullet: body,
      listBulletPadding: const EdgeInsets.only(right: 4),
      tableHead: body.copyWith(fontWeight: FontWeight.w600),
      tableBody: body,
      tableHeadAlign: TextAlign.start,
      tablePadding: const EdgeInsets.only(bottom: 4),
      tableBorder: TableBorder.all(color: colors.outlineVariant),
      tableColumnWidth: const IntrinsicColumnWidth(),
      tableCellsPadding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      tableCellsDecoration: const BoxDecoration(),
      blockquotePadding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
      blockquoteDecoration: BoxDecoration(
        border: Border(left: BorderSide(color: colors.outline, width: 3)),
      ),
      codeblockPadding: const EdgeInsets.all(12),
      codeblockDecoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(6),
      ),
      horizontalRuleDecoration: BoxDecoration(border: Border(top: line)),
    );
  }
}
