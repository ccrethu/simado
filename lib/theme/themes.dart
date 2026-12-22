import 'package:material_ui/material_ui.dart';

/// The colours of one theme in its light or its dark form.
class Palette {
  const Palette({
    required this.background,
    required this.panel,
    required this.text,
    required this.muted,
    required this.line,
    required this.accent,
  });

  /// Behind the text and the preview.
  final Color background;

  /// What lies on the background: menus, windows, code.
  final Color panel;

  final Color text;

  /// Text of less weight: the status line, quotes.
  final Color muted;

  /// Dividers and table lines.
  final Color line;

  /// Links, buttons, the cursor.
  final Color accent;
}

/// A theme the user can choose: a known set of colours with a light and a
/// dark form. Which of the two is shown is the "Appearance" setting.
class ThemePreset {
  const ThemePreset(this.id, this.name, {this.light, this.dark});

  /// What the settings store.
  final String id;

  /// The theme's own name, the same in every language.
  final String name;

  /// Null for Simado's own colours, which Material makes from one colour.
  final Palette? light;
  final Palette? dark;
}

const _simadoSeed = Color(0xFF3F6C8F);

/// The themes on offer, the first being the one a new installation has.
const themePresets = <ThemePreset>[
  ThemePreset('simado', 'Simado'),
  ThemePreset(
    'solarized',
    'Solarized',
    light: Palette(
      background: Color(0xFFFDF6E3),
      panel: Color(0xFFEEE8D5),
      text: Color(0xFF50666D),
      muted: Color(0xFF657B83),
      line: Color(0xFFDDD6C1),
      accent: Color(0xFF268BD2),
    ),
    dark: Palette(
      background: Color(0xFF002B36),
      panel: Color(0xFF073642),
      text: Color(0xFF93A1A1),
      muted: Color(0xFF839496),
      line: Color(0xFF12414D),
      accent: Color(0xFF268BD2),
    ),
  ),
  ThemePreset(
    'gruvbox',
    'Gruvbox',
    light: Palette(
      background: Color(0xFFFBF1C7),
      panel: Color(0xFFEBDBB2),
      text: Color(0xFF3C3836),
      muted: Color(0xFF7C6F64),
      line: Color(0xFFD5C4A1),
      accent: Color(0xFF076678),
    ),
    dark: Palette(
      background: Color(0xFF282828),
      panel: Color(0xFF3C3836),
      text: Color(0xFFEBDBB2),
      muted: Color(0xFFA89984),
      line: Color(0xFF504945),
      accent: Color(0xFF83A598),
    ),
  ),
  ThemePreset(
    'nord',
    'Nord',
    light: Palette(
      background: Color(0xFFECEFF4),
      panel: Color(0xFFE5E9F0),
      text: Color(0xFF2E3440),
      muted: Color(0xFF4C566A),
      line: Color(0xFFD8DEE9),
      accent: Color(0xFF5E81AC),
    ),
    dark: Palette(
      background: Color(0xFF2E3440),
      panel: Color(0xFF3B4252),
      text: Color(0xFFECEFF4),
      muted: Color(0xFFD8DEE9),
      line: Color(0xFF434C5E),
      accent: Color(0xFF88C0D0),
    ),
  ),
  ThemePreset(
    'catppuccin',
    'Catppuccin',
    light: Palette(
      background: Color(0xFFEFF1F5),
      panel: Color(0xFFE6E9EF),
      text: Color(0xFF4C4F69),
      muted: Color(0xFF6C6F85),
      line: Color(0xFFCCD0DA),
      accent: Color(0xFF8839EF),
    ),
    dark: Palette(
      background: Color(0xFF1E1E2E),
      panel: Color(0xFF313244),
      text: Color(0xFFCDD6F4),
      muted: Color(0xFFA6ADC8),
      line: Color(0xFF45475A),
      accent: Color(0xFFCBA6F7),
    ),
  ),
  ThemePreset(
    'github',
    'GitHub',
    light: Palette(
      background: Color(0xFFFFFFFF),
      panel: Color(0xFFF6F8FA),
      text: Color(0xFF1F2328),
      muted: Color(0xFF656D76),
      line: Color(0xFFD0D7DE),
      accent: Color(0xFF0969DA),
    ),
    dark: Palette(
      background: Color(0xFF0D1117),
      panel: Color(0xFF161B22),
      text: Color(0xFFE6EDF3),
      muted: Color(0xFF8B949E),
      line: Color(0xFF30363D),
      accent: Color(0xFF58A6FF),
    ),
  ),
  ThemePreset(
    'tokyo-night',
    'Tokyo Night',
    light: Palette(
      background: Color(0xFFE1E2E7),
      panel: Color(0xFFE9E9EC),
      text: Color(0xFF343B58),
      muted: Color(0xFF6172B0),
      line: Color(0xFFC4C8DA),
      accent: Color(0xFF2E7DE9),
    ),
    dark: Palette(
      background: Color(0xFF1A1B26),
      panel: Color(0xFF24283B),
      text: Color(0xFFC0CAF5),
      muted: Color(0xFF9AA5CE),
      line: Color(0xFF3B4261),
      accent: Color(0xFF7AA2F7),
    ),
  ),
  ThemePreset(
    'one',
    'One',
    light: Palette(
      background: Color(0xFFFAFAFA),
      panel: Color(0xFFEAEAEB),
      text: Color(0xFF383A42),
      muted: Color(0xFF696C77),
      line: Color(0xFFDBDBDC),
      accent: Color(0xFF4078F2),
    ),
    dark: Palette(
      background: Color(0xFF282C34),
      panel: Color(0xFF21252B),
      text: Color(0xFFABB2BF),
      muted: Color(0xFF8A919D),
      line: Color(0xFF3E4451),
      accent: Color(0xFF61AFEF),
    ),
  ),
  ThemePreset(
    'rose-pine',
    'Rosé Pine',
    light: Palette(
      background: Color(0xFFFAF4ED),
      panel: Color(0xFFF2E9E1),
      text: Color(0xFF575279),
      muted: Color(0xFF797593),
      line: Color(0xFFDFDAD9),
      accent: Color(0xFF907AA9),
    ),
    dark: Palette(
      background: Color(0xFF191724),
      panel: Color(0xFF26233A),
      text: Color(0xFFE0DEF4),
      muted: Color(0xFF908CAA),
      line: Color(0xFF403D52),
      accent: Color(0xFFC4A7E7),
    ),
  ),
];

/// The theme with [id], or the first one for an id that is not known
/// (a settings file of another version).
ThemePreset presetById(String? id) => themePresets.firstWhere(
  (preset) => preset.id == id,
  orElse: () => themePresets.first,
);

/// The app's look for [preset] in its light or dark form.
ThemeData buildTheme(ThemePreset preset, Brightness brightness) {
  final palette = brightness == Brightness.dark ? preset.dark : preset.light;
  final ColorScheme scheme;
  if (palette == null) {
    scheme = ColorScheme.fromSeed(
      seedColor: _simadoSeed,
      brightness: brightness,
    );
  } else {
    final selected = Color.lerp(palette.background, palette.accent, 0.15)!;
    final onAccent = palette.accent.computeLuminance() > 0.28
        ? const Color(0xFF16161D)
        : const Color(0xFFFFFFFF);
    scheme =
        ColorScheme.fromSeed(
          seedColor: palette.accent,
          brightness: brightness,
        ).copyWith(
          surface: palette.background,
          surfaceDim: palette.background,
          surfaceBright: palette.background,
          surfaceContainerLowest: palette.background,
          surfaceContainerLow: palette.panel,
          surfaceContainer: palette.panel,
          surfaceContainerHigh: palette.panel,
          surfaceContainerHighest: palette.panel,
          surfaceTint: Colors.transparent,
          onSurface: palette.text,
          onSurfaceVariant: palette.muted,
          outline: palette.muted,
          outlineVariant: palette.line,
          primary: palette.accent,
          onPrimary: onAccent,
          primaryContainer: selected,
          onPrimaryContainer: palette.text,
          secondary: palette.accent,
          onSecondary: onAccent,
          secondaryContainer: selected,
          onSecondaryContainer: palette.text,
          inverseSurface: palette.text,
          onInverseSurface: palette.background,
          inversePrimary: palette.accent,
        );
  }
  return ThemeData(
    colorScheme: scheme,
    visualDensity: VisualDensity.compact,
    // The chosen one of a few options in the accent colour: the default
    // tint is hard to tell from the others in the dark themes.
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        selectedBackgroundColor: scheme.primary,
        selectedForegroundColor: scheme.onPrimary,
      ),
    ),
  );
}
