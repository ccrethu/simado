import 'package:material_ui/material_ui.dart';

import 'editor/editor_page.dart';
import 'l10n/app_localizations.dart';
import 'settings/settings.dart';
import 'texts/l10n_context.dart';
import 'theme/themes.dart';

class SimadoApp extends StatelessWidget {
  const SimadoApp({super.key, required this.settings, this.initialPath});

  /// What the user chose: the app follows its changes.
  final Settings settings;

  /// A file to open at the start.
  final String? initialPath;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => MaterialApp(
        onGenerateTitle: (context) => context.l10n.appTitle,
        debugShowCheckedModeBanner: false,
        theme: buildTheme(settings.preset, Brightness.light),
        darkTheme: buildTheme(settings.preset, Brightness.dark),
        themeMode: settings.themeMode,
        // material_ui brings its own Material localizations (the ones in
        // flutter_localizations belong to the former library).
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        locale: switch (settings.language) {
          final code? => Locale(code),
          null => null,
        },
        home: EditorPage(settings: settings, initialPath: initialPath),
      ),
    );
  }
}
