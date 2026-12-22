import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../texts/l10n_context.dart';
import 'settings.dart';
import 'settings_parts.dart';
import 'text_look.dart';

/// How the texts are set: font, size and spacing of the editor and of
/// the preview.
class TextSettings extends StatelessWidget {
  const TextSettings({super.key, required this.settings});

  final Settings settings;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final changed =
        settings.editorText != TextLook.editor ||
        settings.previewText != TextLook.preview;
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 24,
      children: [
        SettingsSection(
          title: l.settingsEditor,
          child: _LookFields(
            name: 'editor',
            look: settings.editorText,
            onChanged: (look) => settings.editorText = look,
          ),
        ),
        SettingsSection(
          title: l.settingsPreview,
          child: _LookFields(
            name: 'preview',
            look: settings.previewText,
            paragraphs: true,
            onChanged: (look) => settings.previewText = look,
          ),
        ),
        TextButton(
          onPressed: changed
              ? () => settings
                  ..editorText = TextLook.editor
                  ..previewText = TextLook.preview
              : null,
          child: Text(l.settingsReset),
        ),
      ],
    );
  }
}

/// What can be set of one [look]. [name] tells the fields of the editor
/// from those of the preview in their keys.
class _LookFields extends StatelessWidget {
  const _LookFields({
    required this.name,
    required this.look,
    required this.onChanged,
    this.paragraphs = false,
  });

  final String name;
  final TextLook look;
  final ValueChanged<TextLook> onChanged;

  /// Whether the text has paragraphs with room between them.
  final bool paragraphs;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Choice<FontKind>(
          key: Key('$name-font'),
          options: {
            FontKind.sans: l.fontSans,
            FontKind.serif: l.fontSerif,
            FontKind.mono: l.fontMono,
            FontKind.custom: l.fontCustom,
          },
          selected: look.font,
          onSelected: (font) => onChanged(look.copyWith(font: font)),
        ),
        if (look.font == FontKind.custom)
          _FontName(
            key: Key('$name-font-name'),
            value: look.fontName,
            onChanged: (value) => onChanged(look.copyWith(fontName: value)),
          ),
        _Slide(
          key: Key('$name-size'),
          label: l.textSize,
          value: look.size,
          span: TextLook.sizes,
          onChanged: (value) => onChanged(look.copyWith(size: value)),
        ),
        _Slide(
          key: Key('$name-line-spacing'),
          label: l.textLineSpacing,
          value: look.lineHeight,
          span: TextLook.lineHeights,
          onChanged: (value) => onChanged(look.copyWith(lineHeight: value)),
        ),
        if (paragraphs)
          _Slide(
            key: Key('$name-block-spacing'),
            label: l.textBlockSpacing,
            value: look.blockSpacing,
            span: TextLook.blockSpacings,
            onChanged: (value) => onChanged(look.copyWith(blockSpacing: value)),
          ),
      ],
    );
  }
}

/// The name of a font to type in. Flutter cannot tell which fonts are
/// installed: a name it does not find leaves the text in the app's font.
class _FontName extends StatefulWidget {
  const _FontName({super.key, required this.value, required this.onChanged});

  final String value;
  final ValueChanged<String> onChanged;

  @override
  State<_FontName> createState() => _FontNameState();
}

class _FontNameState extends State<_FontName> {
  late final _name = TextEditingController(text: widget.value);

  @override
  void didUpdateWidget(_FontName old) {
    super.didUpdateWidget(old);
    // Changed from outside, not by typing here.
    if (widget.value != _name.text) _name.text = widget.value;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _name,
      onChanged: widget.onChanged,
      textAlign: TextAlign.center,
      decoration: InputDecoration(
        isDense: true,
        border: const OutlineInputBorder(),
        hintText: context.l10n.fontNameHint,
      ),
    );
  }
}

/// A number to set with a slider, between its [label] and its value.
class _Slide extends StatelessWidget {
  const _Slide({
    super.key,
    required this.label,
    required this.value,
    required this.span,
    required this.onChanged,
  });

  final String label;
  final double value;
  final Span span;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final steps = ((span.max - span.min) / span.step).round();
    final number = NumberFormat.decimalPatternDigits(
      locale: Localizations.localeOf(context).toString(),
      decimalDigits: span.step < 1 ? 1 : 0,
    );
    // Lower than a slider asks for, so that a page holds all of them.
    return SizedBox(
      height: 32,
      child: Row(
        children: [
          SizedBox(width: 130, child: Text(label)),
          Expanded(
            child: Slider(
              value: value,
              min: span.min,
              max: span.max,
              divisions: steps,
              // The slider's own steps are not exact tenths.
              onChanged: (value) => onChanged(
                span.min + ((value - span.min) / span.step).round() * span.step,
              ),
            ),
          ),
          SizedBox(
            width: 40,
            child: Text(number.format(value), textAlign: TextAlign.end),
          ),
        ],
      ),
    );
  }
}
