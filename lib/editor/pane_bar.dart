import 'package:material_ui/material_ui.dart';

/// A bar above or below the text and its preview: [child] fills it from
/// the start, [trailing] (the menu button) sits at its end.
class PaneBar extends StatelessWidget {
  const PaneBar({super.key, required this.child, this.trailing});

  final Widget child;
  final Widget? trailing;

  static const height = 36.0;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: SizedBox(
        height: height,
        child: Row(
          children: [
            Expanded(child: child),
            ?trailing,
          ],
        ),
      ),
    );
  }
}
