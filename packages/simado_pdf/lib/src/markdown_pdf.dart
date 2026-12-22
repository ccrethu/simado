import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:markdown/markdown.dart' as md;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'formulas.dart';
import 'pdf_page.dart';
import 'text_pdf.dart';

/// Gives the bytes of the picture a text names as [source], or null
/// when there is none to be had.
typedef PictureLoader = Uint8List? Function(String source);

/// The Markdown [text] as a formatted page, like the preview shows it.
///
/// [formulas] are the pictures of its formulas ([formulasOf]); one that
/// is missing is printed as its source, as the preview does with a
/// formula that has a mistake. [picture] reads the pictures of the text;
/// without it, or without a picture, their describing text is printed.
Future<Uint8List> markdownPdf(
  String text,
  PdfPages pages, {
  Map<Formula, FormulaPicture> formulas = const {},
  PictureLoader? picture,
}) => pages.save(
  MarkdownWidgets(
    pages,
    formulas: formulas,
    picture: picture,
  ).blocks(parseMarkdown(text)),
);

/// Turns parsed Markdown into what the `pdf` package lays out.
///
/// What stands one below the other (paragraphs, the items of a list,
/// the lines of code) is kept as separate pieces wherever possible, so
/// that a page can end between them.
class MarkdownWidgets {
  MarkdownWidgets(this.pages, {this.formulas = const {}, this.picture});

  /// A point for every pixel of the preview's measures: 0.75.
  static const pixel = 0.75;

  static const _link = PdfColor.fromInt(0xFF1A5FB4);
  static const _error = PdfColor.fromInt(0xFFB3261E);
  static const _line = PdfColor.fromInt(0xFFBBBBBB);
  static const _shade = PdfColor.fromInt(0xFFEEEEEE);

  /// The sizes of the headings, as multiples of the text's.
  static const _headings = {
    'h1': 1.75,
    'h2': 1.5,
    'h3': 1.375,
    'h4': 1.0,
    'h5': 0.875,
    'h6': 0.875,
  };

  static const _blockTags = {
    'p',
    'ul',
    'ol',
    'pre',
    'blockquote',
    'table',
    'hr',
    'mathblock',
    ..._headingTags,
  };
  static const _headingTags = {'h1', 'h2', 'h3', 'h4', 'h5', 'h6'};

  final PdfPages pages;
  final Map<Formula, FormulaPicture> formulas;
  final PictureLoader? picture;

  final _formulaImages = <Formula, pw.ImageProvider>{};

  /// The colour of the text; a quote has another.
  PdfColor _color = PdfColors.black;

  double get _size => pages.look.size;
  double get _indent => _size * 1.75;

  /// The [nodes] of a text as pieces one below the other, each with the
  /// room to the next below it.
  List<pw.Widget> blocks(List<md.Node> nodes) =>
      _stack(nodes, pages.look.blockSpacing, trailing: true);

  /// The blocks of [nodes] with [gap] between them, and after the last
  /// if [trailing].
  List<pw.Widget> _stack(
    List<md.Node> nodes,
    double gap, {
    required bool trailing,
  }) {
    final groups = [
      for (final node in nodes)
        if (_block(node) case final widgets when widgets.isNotEmpty) widgets,
    ];
    return [
      for (final (index, group) in groups.indexed) ...[
        ...group.take(group.length - 1),
        if (trailing || index < groups.length - 1)
          _below(group.last, gap)
        else
          group.last,
      ],
    ];
  }

  static pw.Widget _below(pw.Widget widget, double gap) => gap <= 0
      ? widget
      : pw.Padding(
          padding: pw.EdgeInsets.only(bottom: gap),
          child: widget,
        );

  /// One block as one or more pieces.
  List<pw.Widget> _block(md.Node node) {
    if (node is! md.Element) {
      final text = node.textContent.trim();
      return text.isEmpty
          ? const []
          : [
              _paragraph([md.Text(text)]),
            ];
    }
    final children = node.children ?? const <md.Node>[];
    switch (node.tag) {
      case 'p':
        return [_paragraph(children)];
      case 'blockquote':
        return _quote(children);
      case 'pre':
        return _code(node.textContent);
      case 'ul' || 'ol':
        return _list(node);
      case 'table':
        return _table(node);
      case 'hr':
        return [
          pw.Container(
            margin: pw.EdgeInsets.symmetric(vertical: _size / 2),
            height: 0.75,
            color: _line,
          ),
        ];
      case 'mathblock':
        return [_formulaBlock(formulaOf(node)!)];
    }
    final heading = _headings[node.tag];
    if (heading != null) {
      return [
        pw.Padding(
          padding: const pw.EdgeInsets.only(top: 12 * pixel, bottom: 4 * pixel),
          child: _text(
            children,
            size: _size * heading,
            style: pw.TextStyle(
              fontWeight: node.tag == 'h6' ? null : pw.FontWeight.bold,
              color: node.tag == 'h6' ? PdfPages.grey : null,
            ),
          ),
        ),
      ];
    }
    // Something else (HTML, say): what it holds, or its text.
    if (children.any((child) => child is md.Element)) {
      return _stack(children, pages.look.blockSpacing, trailing: false);
    }
    return _block(md.Text(node.textContent));
  }

  pw.Widget _paragraph(List<md.Node> nodes) => _text(nodes);

  /// Running text of [nodes] in [size], with [style] on top of the
  /// text's own.
  pw.Widget _text(
    List<md.Node> nodes, {
    double? size,
    pw.TextStyle? style,
    pw.TextAlign? align,
    String lead = '',
  }) {
    final points = size ?? _size;
    return pw.RichText(
      // A paragraph may go on on the next page.
      overflow: pw.TextOverflow.span,
      textAlign: align,
      text: pw.TextSpan(
        style: pages
            .style(pages.text, size: points)
            .copyWith(color: _color)
            .merge(style),
        children: [
          if (lead.isNotEmpty) pw.TextSpan(text: lead),
          ..._spans(nodes, points),
        ],
      ),
    );
  }

  List<pw.InlineSpan> _spans(List<md.Node> nodes, double size) => [
    for (final node in nodes) _span(node, size),
  ];

  pw.InlineSpan _span(md.Node node, double size) {
    if (node is! md.Element) {
      // A line end inside a paragraph is a space, as on the screen.
      return pw.TextSpan(
        // An endless run without a space gets places to break at.
        text: breakable(node.textContent.replaceAll('\n', ' ')).join(' '),
      );
    }
    pw.TextSpan styled(pw.TextStyle style, {String? href}) => pw.TextSpan(
      style: style,
      annotation: href == null ? null : pw.AnnotationUrl(href),
      children: _spans(node.children ?? const [], size),
    );
    switch (node.tag) {
      case 'strong':
        return styled(const pw.TextStyle(fontWeight: pw.FontWeight.bold));
      case 'em':
        return styled(const pw.TextStyle(fontStyle: pw.FontStyle.italic));
      case 'del':
        return styled(
          const pw.TextStyle(decoration: pw.TextDecoration.lineThrough),
        );
      case 'a':
        final href = node.attributes['href'];
        final uri = href == null ? null : Uri.tryParse(href);
        // Web and mail addresses only, as in the preview.
        final follow =
            uri != null &&
            const {'http', 'https', 'mailto'}.contains(uri.scheme);
        return styled(
          const pw.TextStyle(
            color: _link,
            decoration: pw.TextDecoration.underline,
          ),
          href: follow ? href : null,
        );
      case 'code':
        return pw.TextSpan(
          text: breakable(node.textContent).join(' '),
          style: _monoStyle(size)
              .copyWith(background: const pw.BoxDecoration(color: _shade)),
        );
      case 'br':
        return const pw.TextSpan(text: '\n');
      case 'input':
        return pw.TextSpan(
          text: node.attributes.containsKey('checked') ? '\u2611 ' : '\u2610 ',
        );
      case 'img':
        return _pictureSpan(node);
    }
    final formula = formulaOf(node);
    if (formula != null) return _formulaSpan(formula, size);
    return styled(const pw.TextStyle());
  }

  /// Code in a line or a block: a bit smaller than the text around it.
  pw.TextStyle _monoStyle(double size) =>
      pages.style(pages.mono, size: size * 0.9).copyWith(color: _color);

  /// A quote: its blocks with a bar at their left. Each block is a
  /// piece of its own (a page can end between them, and inside them),
  /// the room between them belonging to the upper one, so that the bar
  /// goes through.
  List<pw.Widget> _quote(List<md.Node> nodes) {
    final before = _color;
    _color = PdfPages.grey;
    final inside = _stack(nodes, pages.look.blockSpacing, trailing: false);
    _color = before;
    const edge = 4 * pixel;
    return [
      for (final (index, piece) in inside.indexed)
        pw.Container(
          padding: pw.EdgeInsets.fromLTRB(
            16 * pixel,
            index == 0 ? edge : 0,
            8 * pixel,
            index == inside.length - 1 ? edge : 0,
          ),
          decoration: const pw.BoxDecoration(
            border: pw.Border(
              left: pw.BorderSide(color: PdfPages.grey, width: 3 * pixel),
            ),
          ),
          child: piece,
        ),
    ];
  }

  /// A block of code: every line a piece of its own on the block's
  /// shade, so that a page can end between two lines, and inside a line
  /// that is longer than a page.
  List<pw.Widget> _code(String source) {
    final style = _monoStyle(_size);
    final text = source.endsWith('\n')
        ? source.substring(0, source.length - 1)
        : source;
    final lines = [for (final line in text.split('\n')) ...breakable(line)];
    const edge = 12 * pixel;
    const round = pw.Radius.circular(6 * pixel);
    return [
      for (final (index, line) in lines.indexed)
        pw.Container(
          padding: pw.EdgeInsets.fromLTRB(
            edge,
            index == 0 ? edge : 0,
            edge,
            index == lines.length - 1 ? edge : 0,
          ),
          decoration: pw.BoxDecoration(
            color: _shade,
            borderRadius: pw.BorderRadius.vertical(
              top: index == 0 ? round : pw.Radius.zero,
              bottom: index == lines.length - 1 ? round : pw.Radius.zero,
            ),
          ),
          child: pw.Text(
            printable(line),
            style: style,
            overflow: pw.TextOverflow.span,
          ),
        ),
    ];
  }

  /// Whether running text of [length] characters in a column of
  /// [width] is short enough to stand beside something else: a bullet,
  /// or the other cells of a table's row. Things side by side cannot go
  /// over a page's end, so only what is far from filling a page may:
  /// about a third of one, by a rough count of its rows.
  bool _fitsBeside(int length, double width) {
    final perRow = math.max(1, width / (_size * 0.5));
    final rows = length / perRow + 1;
    return rows * _size * pages.look.lineHeight < pages.height / 3;
  }

  /// The items of a list: each a bullet or number with what belongs to
  /// it, indented.
  List<pw.Widget> _list(md.Element list) {
    final gap = _size * 0.3;
    var number = int.tryParse(list.attributes['start'] ?? '') ?? 1;
    final items = [
      for (final child in list.children ?? const <md.Node>[])
        if (child is md.Element && child.tag == 'li') child,
    ];
    final widgets = <pw.Widget>[];
    for (final (index, item) in items.indexed) {
      final children = item.children ?? const <md.Node>[];
      // What the item starts with as running text, and what follows.
      final List<md.Node> lead;
      final List<md.Node> rest;
      final first = children.firstOrNull;
      if (first is md.Element && first.tag == 'p') {
        lead = first.children ?? const [];
        rest = children.sublist(1);
      } else {
        final block = children.indexWhere(
          (child) => child is md.Element && _blockTags.contains(child.tag),
        );
        lead = block < 0 ? children : children.sublist(0, block);
        rest = block < 0 ? const [] : children.sublist(block);
      }
      final task = lead.firstOrNull;
      final marker = task is md.Element && task.tag == 'input'
          ? ''
          : list.tag == 'ol'
          ? '$number.'
          : '\u2022';
      number++;

      final parts = <pw.Widget>[];
      if (lead.isNotEmpty) {
        final length = lead.fold(
          0,
          (sum, node) => sum + node.textContent.length,
        );
        if (marker.isEmpty) {
          parts.add(_text(lead));
        } else if (!_fitsBeside(length, pages.width - _indent)) {
          parts.add(_text(lead, lead: '$marker '));
        } else {
          parts.add(
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.SizedBox(
                  width: _indent,
                  child: pw.Padding(
                    padding: pw.EdgeInsets.only(right: _size * 0.4),
                    child: _text([md.Text(marker)], align: pw.TextAlign.right),
                  ),
                ),
                pw.Expanded(child: _text(lead)),
              ],
            ),
          );
        }
      }
      final below = _stack(rest, gap, trailing: false);
      final indented = <pw.Widget>[
        ...parts.map(
          (part) => part is pw.Row
              ? part
              : pw.Padding(
                  padding: pw.EdgeInsets.only(left: _indent),
                  child: part,
                ),
        ),
        for (final part in below)
          pw.Padding(
            padding: pw.EdgeInsets.only(left: _indent),
            child: part,
          ),
      ];
      if (indented.isEmpty) continue;
      if (parts.isNotEmpty && below.isNotEmpty) {
        indented[0] = _below(indented[0], gap);
      }
      if (index < items.length - 1) {
        indented[indented.length - 1] = _below(indented.last, gap);
      }
      widgets.addAll(indented);
    }
    return widgets;
  }

  /// A table. One with a cell that could be higher than a page is
  /// printed cell below cell, row after row with a line between them:
  /// the cells of a row cannot go over a page's end.
  List<pw.Widget> _table(md.Element table) {
    final rows = <(bool, List<md.Element>)>[];
    void collect(List<md.Node> nodes) {
      for (final node in nodes) {
        if (node is! md.Element) continue;
        if (node.tag == 'tr') {
          final cells = [
            for (final cell in node.children ?? const <md.Node>[])
              if (cell is md.Element) cell,
          ];
          rows.add((cells.any((cell) => cell.tag == 'th'), cells));
        } else {
          collect(node.children ?? const []);
        }
      }
    }

    collect(table.children ?? const []);
    final columns = rows.fold(0, (most, row) => math.max(most, row.$2.length));
    pw.Widget cell(md.Element cell, {required bool head}) => _text(
      cell.children ?? const [],
      style: head ? const pw.TextStyle(fontWeight: pw.FontWeight.bold) : null,
      align: _alignOf(cell),
    );
    final fits = rows.every(
      (row) => row.$2.every(
        (cell) => _fitsBeside(cell.textContent.length, pages.width / columns),
      ),
    );
    if (!fits) {
      return [
        for (final (index, (head, cells)) in rows.indexed) ...[
          if (index > 0)
            pw.Container(
              margin: pw.EdgeInsets.symmetric(vertical: _size / 3),
              height: 0.5,
              color: _line,
            ),
          for (final one in cells) cell(one, head: head),
        ],
      ];
    }
    return [
      pw.Table(
        border: pw.TableBorder.all(color: _line, width: 0.5),
        defaultColumnWidth: const pw.IntrinsicColumnWidth(),
        tableWidth: pw.TableWidth.min,
        children: [
          for (final (head, cells) in rows)
            pw.TableRow(
              repeat: head,
              children: [
                for (var column = 0; column < columns; column++)
                  pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(
                      horizontal: 10 * pixel,
                      vertical: 6 * pixel,
                    ),
                    child: column < cells.length
                        ? cell(cells[column], head: head)
                        : pw.SizedBox(),
                  ),
              ],
            ),
        ],
      ),
    ];
  }

  static pw.TextAlign? _alignOf(md.Element cell) {
    final align =
        '${cell.attributes['align'] ?? ''} ${cell.attributes['style'] ?? ''}';
    if (align.contains('right')) return pw.TextAlign.right;
    if (align.contains('center')) return pw.TextAlign.center;
    return null;
  }

  pw.InlineSpan _pictureSpan(md.Element element) {
    final source = element.attributes['src'] ?? '';
    final bytes = source.isEmpty ? null : picture?.call(source);
    final widget = bytes == null ? null : _picture(source, bytes);
    if (widget == null) {
      return pw.TextSpan(text: element.attributes['alt'] ?? '');
    }
    return pw.WidgetSpan(child: widget);
  }

  /// The picture in [bytes], a point for every pixel, but no larger
  /// than a page. Null if it cannot be read.
  pw.Widget? _picture(String source, Uint8List bytes) {
    final widest = pages.width;
    final highest = pages.height * 0.9;
    try {
      if (source.toLowerCase().split('?').first.endsWith('.svg')) {
        return pw.ConstrainedBox(
          constraints: pw.BoxConstraints(maxWidth: widest, maxHeight: highest),
          child: pw.SvgImage(svg: utf8.decode(bytes)),
        );
      }
      final image = pw.MemoryImage(bytes);
      final width = image.width! * pixel;
      final height = image.height! * pixel;
      final scale = [1.0, widest / width, highest / height].reduce(math.min);
      return pw.Image(image, width: width * scale, height: height * scale);
    } on Object {
      return null;
    }
  }

  pw.ImageProvider? _formulaImage(Formula formula) {
    final drawn = formulas[formula];
    if (drawn == null) return null;
    return _formulaImages[formula] ??= pw.MemoryImage(drawn.png);
  }

  /// A formula that could not be drawn: its source.
  pw.TextSpan _formulaSource(Formula formula, double size) => pw.TextSpan(
    text: formula.source,
    style: _monoStyle(size).copyWith(color: _error),
  );

  pw.InlineSpan _formulaSpan(Formula formula, double size) {
    final image = _formulaImage(formula);
    if (image == null) return _formulaSource(formula, size);
    final drawn = formulas[formula]!;
    // In a heading the text is larger than the formula was drawn for.
    final scale = size / _size;
    return pw.WidgetSpan(
      // The picture stands on the line: down by what is below it.
      baseline: -(drawn.height - drawn.baseline) * scale,
      child: pw.Image(
        image,
        width: drawn.width * scale,
        height: drawn.height * scale,
      ),
    );
  }

  pw.Widget _formulaBlock(Formula formula) {
    final image = _formulaImage(formula);
    if (image == null) {
      return pw.RichText(text: _formulaSource(formula, _size));
    }
    final drawn = formulas[formula]!;
    final scale = [
      1.0,
      pages.width / drawn.width,
      pages.height * 0.9 / drawn.height,
    ].reduce(math.min);
    return pw.Container(
      alignment: pw.Alignment.center,
      padding: const pw.EdgeInsets.symmetric(vertical: 4 * pixel),
      child: pw.Image(
        image,
        width: drawn.width * scale,
        height: drawn.height * scale,
      ),
    );
  }
}
