import 'package:flutter/widgets.dart';

import '../theme/fonts.dart';

/// The kinds of font to choose from: three that every system has, and
/// one by its name.
enum FontKind { sans, serif, mono, custom }

/// From where to where a number of [TextLook] can be set, and in which
/// steps.
typedef Span = ({double min, double max, double step});

/// How a text is set: its font, its size and the room between its lines
/// and its paragraphs. The editor has one and the preview has one.
@immutable
class TextLook {
  const TextLook({
    required this.font,
    this.fontName = '',
    required this.size,
    required this.lineHeight,
    this.blockSpacing = 12,
  });

  /// The editor as it is without a choice.
  static const editor = TextLook(
    font: FontKind.mono,
    size: 14,
    lineHeight: 1.4,
  );

  /// The preview as it is without a choice.
  static const preview = TextLook(
    font: FontKind.sans,
    size: 16,
    lineHeight: 1.5,
  );

  static const Span sizes = (min: 8, max: 32, step: 1);
  static const Span lineHeights = (min: 1, max: 2.5, step: 0.1);
  static const Span blockSpacings = (min: 0, max: 40, step: 2);

  final FontKind font;

  /// The name of an installed font, used when [font] is
  /// [FontKind.custom]. It is kept with the other kinds, so that going
  /// back to it does not ask for the name again.
  final String fontName;

  /// The size of the text.
  final double size;

  /// The height of a line, as a multiple of [size].
  final double lineHeight;

  /// The room between two paragraphs. Only the preview has paragraphs.
  final double blockSpacing;

  /// The font, as a style to merge into another. The app's own font and
  /// a font without a name change nothing.
  TextStyle get family => switch (font) {
    FontKind.sans => const TextStyle(),
    FontKind.serif => serif,
    FontKind.mono => monospace,
    FontKind.custom =>
      fontName.trim().isEmpty
          ? const TextStyle()
          : TextStyle(fontFamily: fontName.trim()),
  };

  /// [base] in this font, size and line height.
  TextStyle applyTo(TextStyle base) =>
      base.merge(family).copyWith(fontSize: size, height: lineHeight);

  TextLook copyWith({
    FontKind? font,
    String? fontName,
    double? size,
    double? lineHeight,
    double? blockSpacing,
  }) => TextLook(
    font: font ?? this.font,
    fontName: fontName ?? this.fontName,
    size: _within(size ?? this.size, sizes),
    lineHeight: _within(lineHeight ?? this.lineHeight, lineHeights),
    blockSpacing: _within(blockSpacing ?? this.blockSpacing, blockSpacings),
  );

  static double _within(double value, Span span) =>
      value.clamp(span.min, span.max).toDouble();

  @override
  bool operator ==(Object other) =>
      other is TextLook &&
      other.font == font &&
      other.fontName == fontName &&
      other.size == size &&
      other.lineHeight == lineHeight &&
      other.blockSpacing == blockSpacing;

  @override
  int get hashCode =>
      Object.hash(font, fontName, size, lineHeight, blockSpacing);
}
