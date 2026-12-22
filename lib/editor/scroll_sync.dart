import 'package:flutter/widgets.dart';
import 'package:simado_text/simado_text.dart';

/// Keeps the text and its preview at the same place: scrolling one moves
/// the other, so that the block at the top of one is at the top of the
/// other.
///
/// Both sides tell where the blocks of the text are: the preview the
/// height each block is drawn at ([setPreview]), the text field the
/// height of the lines these blocks start on ([setEditor]). Between two
/// blocks the way is shared evenly.
class ScrollSync {
  ScrollController? _editor;
  ScrollController? _preview;

  /// For lines of the text, the heights they are at in the text field.
  List<double> Function(List<int> lines)? _editorTops;

  /// The lines the blocks start on, with the line after the last; and
  /// the heights of both sides for them.
  List<double>? _lines;
  Anchors? _editorMap;
  Anchors? _previewMap;

  /// Set while this object moves a side itself, which is no scrolling by
  /// the user.
  bool _moving = false;

  /// The text field that is shown: its scroll position and how it finds
  /// the height of lines. Call [editorChanged] once it is laid out.
  void setEditor(
    ScrollController controller,
    List<double> Function(List<int> lines) topsOf,
  ) {
    if (!identical(_editor, controller)) {
      _editor?.removeListener(_editorScrolled);
      _editor = controller;
      controller.addListener(_editorScrolled);
    }
    _editorTops = topsOf;
    // Not followed from here: this is called while widgets are built.
    _editorMap = null;
  }

  /// The text field with [controller] is not shown any more. Nothing
  /// happens when another one has taken its place by now: a new field
  /// is there before the one it replaces is gone.
  void removeEditor(ScrollController controller) {
    if (!identical(_editor, controller)) return;
    controller.removeListener(_editorScrolled);
    _editor = null;
    _editorTops = null;
    _editorMap = null;
  }

  /// The preview's scroll position.
  void setPreview(ScrollController controller) {
    if (identical(_preview, controller)) return;
    _preview?.removeListener(_previewScrolled);
    _preview = controller;
    controller.addListener(_previewScrolled);
  }

  /// The preview with [controller] is not shown any more; as with
  /// [removeEditor], unless another one has taken its place.
  void removePreview(ScrollController controller) {
    if (!identical(_preview, controller)) return;
    controller.removeListener(_previewScrolled);
    _preview = null;
    _lines = null;
    _previewMap = null;
  }

  /// Where the preview has drawn the blocks: the [lines] they start on
  /// and their heights, both with a last entry for the end of the text.
  /// The preview then goes to where the text is.
  void setBlocks(List<int> lines, List<double> previewTops) {
    _lines = [for (final line in lines) line.toDouble()];
    _previewMap = Anchors(_lines!, previewTops);
    editorChanged();
  }

  /// The text field has another size or another text: its lines are
  /// looked up again, and the preview follows it. Not to be called while
  /// widgets are built or laid out.
  void editorChanged() {
    _editorMap = null;
    followEditor();
  }

  /// Moves the preview to where the text is.
  void followEditor() => _follow(_editor, _preview, toPreview: true);

  void _editorScrolled() {
    if (!_moving) followEditor();
  }

  void _previewScrolled() {
    if (!_moving) _follow(_preview, _editor, toPreview: false);
  }

  Anchors? _editorAnchors() {
    final lines = _lines;
    final topsOf = _editorTops;
    if (lines == null || topsOf == null) return null;
    return _editorMap ??= Anchors(
      lines,
      topsOf([for (final line in lines) line.toInt()]),
    );
  }

  void _follow(
    ScrollController? source,
    ScrollController? target, {
    required bool toPreview,
  }) {
    if (source == null || target == null) return;
    if (!source.hasClients || !target.hasClients) return;
    final editorMap = _editorAnchors();
    final previewMap = _previewMap;
    if (editorMap == null || previewMap == null) return;

    final from = source.position;
    final to = target.position;
    final double wanted;
    if (from.pixels <= from.minScrollExtent) {
      wanted = to.minScrollExtent;
    } else if (from.pixels >= from.maxScrollExtent) {
      // The ends belong together, whatever the blocks say.
      wanted = to.maxScrollExtent;
    } else if (toPreview) {
      wanted = previewMap.forward(editorMap.back(from.pixels));
    } else {
      wanted = editorMap.forward(previewMap.back(from.pixels));
    }
    final pixels = wanted.clamp(to.minScrollExtent, to.maxScrollExtent);
    if ((pixels - to.pixels).abs() < 0.5) return;
    _moving = true;
    try {
      target.jumpTo(pixels);
    } finally {
      _moving = false;
    }
  }

  void dispose() {
    _editor?.removeListener(_editorScrolled);
    _preview?.removeListener(_previewScrolled);
    _editor = null;
    _preview = null;
  }
}
