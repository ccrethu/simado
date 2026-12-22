import 'package:material_ui/material_ui.dart';

/// A part of a dialog with things to set: its title, centred, above what is set there,
/// which takes the full width. So all parts have the same edges.
class FormSection extends StatelessWidget {
  const FormSection({super.key, required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        Text(
          title,
          textAlign: TextAlign.center,
          style: theme.textTheme.labelLarge!.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        child,
      ],
    );
  }
}

/// One of a few [options] (value and its label), all visible side by side
/// over the full width.
class Choice<T> extends StatelessWidget {
  const Choice({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
    this.icons = const {},
  });

  final Map<T, String> options;
  final Map<T, IconData> icons;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<T>(
      showSelectedIcon: false,
      // All options share the full width evenly.
      expandedInsets: EdgeInsets.zero,
      segments: [
        for (final MapEntry(:key, :value) in options.entries)
          ButtonSegment(
            value: key,
            icon: icons.containsKey(key) ? Icon(icons[key]) : null,
            label: Text(value),
          ),
      ],
      selected: {selected},
      onSelectionChanged: (selection) => onSelected(selection.single),
    );
  }
}
