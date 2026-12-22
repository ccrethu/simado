import 'package:material_ui/material_ui.dart';

import '../texts/l10n_context.dart';
import '../theme/monospace.dart';
import 'document.dart';

/// The text of one document to write in. Each open document has its own,
/// so each keeps its cursor, its place in the text and its undo steps
/// while another one is shown.
class EditorField extends StatefulWidget {
  const EditorField({super.key, required this.document, required this.active});

  final Document document;

  /// Whether this is the document being shown: it then takes the keys.
  final bool active;

  @override
  State<EditorField> createState() => _EditorFieldState();
}

class _EditorFieldState extends State<EditorField> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    if (widget.active) _focus.requestFocus();
  }

  @override
  void didUpdateWidget(EditorField old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) _focus.requestFocus();
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      key: const Key('editor'),
      controller: widget.document.text,
      focusNode: _focus,
      expands: true,
      maxLines: null,
      textAlignVertical: TextAlignVertical.top,
      keyboardType: TextInputType.multiline,
      style: monospace.copyWith(fontSize: 14, height: 1.4),
      decoration: InputDecoration(
        border: InputBorder.none,
        contentPadding: const EdgeInsets.all(16),
        hintText: context.l10n.editorHint,
      ),
    );
  }
}
