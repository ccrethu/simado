import 'package:material_ui/material_ui.dart';

import 'app.dart';

/// Starts the app. A path given on the command line is opened, so the
/// system's "Open with" works.
void main(List<String> args) {
  runApp(SimadoApp(initialPath: args.isEmpty ? null : args.first));
}
