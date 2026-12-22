import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:simado_text/simado_text.dart';

import '../settings/text_look.dart';
import '../texts/l10n_context.dart';
import 'document.dart';
import 'scroll_sync.dart';

/// The text of one document to write in. Each open document has its own,
/// so each keeps its cursor, its place in the text and its undo steps
/// while another one is shown.
class EditorField extends StatefulWidget {
  const EditorField({
    super.key,
    required this.document,
    required this.active,
    required this.sync,
    this.look = TextLook.editor,
  });

  final Document document;

  /// Font, size and line height of the text.
  final TextLook look;

  /// Whether this is the document being shown: it then takes the keys
  /// and the preview scrolls with it.
  final bool active;

  final ScrollSync sync;

  @override
  State<EditorField> createState() => _EditorFieldState();
}

class _EditorFieldState extends State<EditorField> {
  final _focus = FocusNode();
  final _scroll = ScrollController();
  final _field = GlobalKey();
  double? _width;

  @override
  void initState() {
    super.initState();
    if (widget.active) _activate();
  }

  @override
  void didUpdateWidget(EditorField old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) _activate();
    if (!widget.active && old.active) _deactivate();
    // Another font or size gives the lines other heights.
    if (widget.active && old.active && widget.look != old.look) {
      _followAfterLayout();
    }
  }

  void _activate() {
    _focus.requestFocus();
    widget.sync.setEditor(_scroll, _topsOf);
    _followAfterLayout();
  }

  /// Lets the preview go to where this text is, once it is laid out.
  void _followAfterLayout() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.active) widget.sync.editorChanged();
    });
  }

  void _deactivate() {
    widget.sync.setEditor(null, null);
  }

  /// The heights the [lines] of the text start at in the scrolled text,
  /// a wrapped line counting with all its rows. A line after the last is
  /// the end of the text.
  List<double> _topsOf(List<int> lines) {
    final editable = _renderEditable();
    if (editable == null || !_scroll.hasClients) {
      return List.filled(lines.length, 0);
    }
    final text = widget.document.text.text;
    final starts = lineStarts(text);
    // Rects are given as shown: the scrolled way is added again.
    final scrolled = _scroll.offset;
    return [
      for (final line in lines)
        if (line < starts.length)
          editable
                  .getLocalRectForCaret(TextPosition(offset: starts[line]))
                  .top +
              scrolled
        else
          editable
                  .getLocalRectForCaret(TextPosition(offset: text.length))
                  .bottom +
              scrolled,
    ];
  }

  RenderEditable? _renderEditable() {
    RenderEditable? found;
    void visit(Element element) {
      if (found != null) return;
      final render = element.renderObject;
      if (render is RenderEditable) {
        found = render;
      } else {
        element.visitChildren(visit);
      }
    }

    _field.currentContext?.visitChildElements(visit);
    return found;
  }

  @override
  void dispose() {
    if (widget.active) widget.sync.setEditor(null, null);
    _scroll.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Another width wraps the lines anew: their heights change.
        if (_width != constraints.maxWidth) {
          _width = constraints.maxWidth;
          if (widget.active) _followAfterLayout();
        }
        return KeyedSubtree(
          key: _field,
          child: TextField(
            key: const Key('editor'),
            controller: widget.document.text,
            focusNode: _focus,
            scrollController: _scroll,
            expands: true,
            maxLines: null,
            textAlignVertical: TextAlignVertical.top,
            keyboardType: TextInputType.multiline,
            style: widget.look.applyTo(const TextStyle()),
            decoration: InputDecoration(
              border: InputBorder.none,
              contentPadding: const EdgeInsets.all(16),
              hintText: context.l10n.editorHint,
            ),
          ),
        );
      },
    );
  }
}
