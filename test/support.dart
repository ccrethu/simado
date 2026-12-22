import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:simado/app.dart';
import 'package:simado/editor/recent_files.dart';
import 'package:simado/print/print_out.dart';
import 'package:simado/settings/settings.dart';

/// The app as a test starts it: with settings and recent files that are
/// not stored, unless the test brings its own.
SimadoApp testApp({
  Settings? settings,
  RecentFiles? recent,
  List<String> open = const [],
  PrintPdf? printPdf,
}) => SimadoApp(
  settings: settings ?? Settings(),
  recent: recent ?? RecentFiles(),
  initialPaths: open,
  // No printer in a test: what would be printed is dropped.
  printPdf: printPdf ?? (name, build) async {},
);

/// Starts the app with the files [open], which are read from disk.
Future<void> pumpAppWithFiles(
  WidgetTester tester,
  List<String> open, {
  Settings? settings,
  RecentFiles? recent,
  PrintPdf? printPdf,
}) async {
  await tester.runAsync(() async {
    await tester.pumpWidget(
      testApp(
        settings: settings,
        recent: recent,
        open: open,
        printPdf: printPdf,
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 300));
  });
  await tester.pump();
}

/// Types [text] into the text field and waits for the preview, which
/// follows a moment after the last key.
Future<void> typeText(WidgetTester tester, String text) async {
  await tester.enterText(find.byKey(const Key('editor')), text);
  await tester.pump(const Duration(milliseconds: 250));
}

/// Opens the menu.
Future<void> openMenu(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Menu'));
  await tester.pumpAndSettle();
}

/// Opens the menu and chooses the entry with [label].
Future<void> chooseFromMenu(WidgetTester tester, String label) async {
  await openMenu(tester);
  // A low window does not show all of the menu at once.
  await tester.ensureVisible(find.text(label));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

/// Lets work on real files that a tap started come to its end. A test's
/// clock does not move by itself and a disk needs real time, once for
/// every step of reading a file: so both get their turn several times.
Future<void> settleFiles(WidgetTester tester) async {
  for (var round = 0; round < 10; round++) {
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
  }
  await tester.pumpAndSettle();
}
