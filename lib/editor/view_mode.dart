import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';

/// What the window shows of the document. The switch in the bar and the
/// entries of the menu are both made from these.
enum ViewMode {
  edit(Icons.edit_outlined),
  split(Icons.vertical_split_outlined),
  preview(Icons.visibility_outlined);

  const ViewMode(this.icon);

  final IconData icon;

  String label(AppLocalizations l) => switch (this) {
    ViewMode.edit => l.menuViewEdit,
    ViewMode.split => l.menuViewSplit,
    ViewMode.preview => l.menuViewPreview,
  };
}

/// The three views side by side in the bar, the one in use marked.
class ViewSwitch extends StatelessWidget {
  const ViewSwitch({super.key, required this.mode, required this.onChanged});

  final ViewMode mode;
  final ValueChanged<ViewMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SegmentedButton<ViewMode>(
      showSelectedIcon: false,
      style: const ButtonStyle(
        visualDensity: VisualDensity(horizontal: -2, vertical: -4),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        iconSize: WidgetStatePropertyAll(16),
      ),
      segments: [
        for (final mode in ViewMode.values)
          ButtonSegment(
            value: mode,
            icon: Icon(mode.icon),
            tooltip: mode.label(l),
          ),
      ],
      selected: {mode},
      onSelectionChanged: (selected) => onChanged(selected.single),
    );
  }
}
