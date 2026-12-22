import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:simado_pdf/simado_pdf.dart';

/// Draws [formulas] as pictures for a PDF file, in black for text of
/// [size] on the screen. A formula with a mistake gets none.
///
/// The formulas can only be drawn as widgets: they are laid out for a
/// moment in the overlay of [context], beside the window where nobody
/// sees them, and a picture is taken of each.
Future<Map<Formula, FormulaPicture>> drawFormulas(
  BuildContext context,
  Set<Formula> formulas, {
  required double size,
}) async {
  if (formulas.isEmpty) return const {};
  final keys = {for (final formula in formulas) formula: GlobalKey()};
  final failed = <Formula>{};
  final entry = OverlayEntry(
    builder: (context) => Positioned(
      left: -100000,
      top: 0,
      child: IgnorePointer(
        // Above the window's pages there is no text style to build on:
        // the formulas would take over the one that marks a mistake.
        child: DefaultTextStyle(
          style: TextStyle(
            inherit: false,
            fontSize: size,
            color: const Color(0xFF000000),
            textBaseline: TextBaseline.alphabetic,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final MapEntry(key: formula, value: key) in keys.entries)
                RepaintBoundary(
                  key: key,
                  child: _Baseline(
                    child: Math.tex(
                      formula.source,
                      textStyle: TextStyle(
                        fontSize: size,
                        color: const Color(0xFF000000),
                      ),
                      mathStyle: formula.display
                          ? MathStyle.display
                          : MathStyle.text,
                      onErrorFallback: (error) {
                        failed.add(formula);
                        return const SizedBox.shrink();
                      },
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
  Overlay.of(context, rootOverlay: true).insert(entry);
  try {
    await WidgetsBinding.instance.endOfFrame;
    final pictures = <Formula, FormulaPicture>{};
    for (final MapEntry(key: formula, value: key) in keys.entries) {
      final boundary = key.currentContext?.findRenderObject();
      if (failed.contains(formula) || boundary is! RenderRepaintBoundary) {
        continue;
      }
      if (boundary.size.isEmpty) continue;
      final image = await boundary.toImage(pixelRatio: _sharpness);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (bytes == null) continue;
      final probe = boundary.child;
      const pixel = MarkdownWidgets.pixel;
      pictures[formula] = FormulaPicture(
        png: bytes.buffer.asUint8List(),
        width: boundary.size.width * pixel,
        height: boundary.size.height * pixel,
        baseline:
            (probe is _RenderBaseline ? probe.baseline : null) ??
            boundary.size.height * pixel,
      );
    }
    return pictures;
  } finally {
    entry
      ..remove()
      ..dispose();
  }
}

/// Dots of the picture for each pixel of the screen: enough for a
/// printer (about 380 dots per inch for text of usual size).
const _sharpness = 4.0;

/// Notes how far below its top the line is its child stands on, which
/// only can be asked while things are laid out.
class _Baseline extends SingleChildRenderObjectWidget {
  const _Baseline({required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderBaseline();
}

class _RenderBaseline extends RenderProxyBox {
  /// In points of a PDF file.
  double? baseline;

  @override
  void performLayout() {
    super.performLayout();
    final distance = child?.getDistanceToBaseline(
      TextBaseline.alphabetic,
      onlyReal: true,
    );
    baseline = distance == null ? null : distance * MarkdownWidgets.pixel;
  }
}
