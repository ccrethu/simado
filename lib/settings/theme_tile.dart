import 'package:material_ui/material_ui.dart';

import '../theme/themes.dart';

/// One theme to choose: a small sample in its colours with its name. It
/// takes the width it is given.
class ThemeTile extends StatelessWidget {
  const ThemeTile({
    super.key,
    required this.preset,
    required this.brightness,
    required this.selected,
    required this.onTap,
  });

  final ThemePreset preset;

  /// The sample shows the form that is in use now.
  final Brightness brightness;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = buildTheme(preset, brightness).colorScheme;
    final frame = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(
            color: selected ? frame.primary : frame.outlineVariant,
            width: selected ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Column(
              spacing: 6,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: 5,
                  children: [
                    for (final color in [
                      colors.onSurface,
                      colors.primary,
                      colors.onSurfaceVariant,
                      colors.surfaceContainerHighest,
                    ])
                      Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: Border.all(color: colors.outlineVariant),
                        ),
                      ),
                  ],
                ),
                Text(
                  preset.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: colors.onSurface,
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
