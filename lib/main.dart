import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'settings/settings.dart';

/// Starts the app. A path given on the command line is opened, so the
/// system's "Open with" works.
Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  final settings = await Settings.load();
  runApp(
    SimadoApp(
      settings: settings,
      initialPath: args.isEmpty ? null : args.first,
    ),
  );
}
