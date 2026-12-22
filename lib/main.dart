import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'editor/recent_files.dart';
import 'settings/settings.dart';
import 'settings/store.dart';

/// Starts the app. Paths given on the command line are opened, so the
/// system's "Open with" works.
Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await openStore();
  runApp(
    SimadoApp(
      settings: Settings(store),
      recent: RecentFiles(store),
      initialPaths: args,
    ),
  );
}
