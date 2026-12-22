import 'package:material_ui/material_ui.dart';

import 'editor_page.dart';

class SimadoApp extends StatelessWidget {
  const SimadoApp({super.key, this.initialPath});

  /// A file to open at the start.
  final String? initialPath;

  static const _seed = Color(0xFF3F6C8F);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Simado',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: _seed),
        visualDensity: VisualDensity.compact,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: _seed,
          brightness: Brightness.dark,
        ),
        visualDensity: VisualDensity.compact,
      ),
      home: EditorPage(initialPath: initialPath),
    );
  }
}
