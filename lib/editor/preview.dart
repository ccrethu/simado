import 'dart:async';

import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme/monospace.dart';
import 'document.dart';

/// The preview of [document], following its text a moment after the last
/// key, so that typing is not held up by formatting the page.
class LivePreview extends StatefulWidget {
  const LivePreview({super.key, required this.document});

  final Document document;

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
    return Preview(text: _text, folder: widget.document.folder);
  }
}

/// The Markdown [text] as a formatted page.
class Preview extends StatelessWidget {
  const Preview({super.key, required this.text, this.folder});

  final String text;

  /// The folder of the file: pictures with a relative path are read from
  /// here.
  final String? folder;

  @override
  Widget build(BuildContext context) {
    return SelectionArea(
      child: Markdown(
        data: text,
        imageDirectory: folder,
        padding: const EdgeInsets.all(24),
        // All styles are given here: the package would take the rest from
        // the theme of Flutter's former Material library, which this app
        // does not use.
        styleSheet: _styles(Theme.of(context)),
        onTapLink: (text, href, title) => _open(href),
      ),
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

  static MarkdownStyleSheet _styles(ThemeData theme) {
    final colors = theme.colorScheme;
    final text = theme.textTheme.apply(
      bodyColor: colors.onSurface,
      displayColor: colors.onSurface,
    );
    final body = text.bodyLarge!.copyWith(height: 1.5);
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
      blockSpacing: 12,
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
