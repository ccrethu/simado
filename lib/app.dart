import 'package:material_ui/material_ui.dart';

import 'editor/editor_page.dart';
import 'editor/recent_files.dart';
import 'l10n/app_localizations.dart';
import 'print/print_out.dart';
import 'settings/settings.dart';
import 'texts/l10n_context.dart';
import 'theme/themes.dart';

class SimadoApp extends StatelessWidget {
  const SimadoApp({
    super.key,
    required this.settings,
    required this.recent,
    this.initialPaths = const [],
    this.printPdf = systemPrint,
  });

  /// What the user chose: the app follows its changes.
  final Settings settings;

  /// The files opened last, for the menu.
  final RecentFiles recent;

  /// Files to open at the start.
  final List<String> initialPaths;

  /// How a document gets to a printer.
  final PrintPdf printPdf;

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
        home: EditorPage(
          settings: settings,
          recent: recent,
          initialPaths: initialPaths,
          printPdf: printPdf,
        ),
      ),
    );
  }
}
