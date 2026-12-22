import 'package:material_ui/material_ui.dart';

import '../settings/settings.dart';
import '../texts/l10n_context.dart';
import '../widgets/form_parts.dart';
import 'paper.dart';
import 'print_job.dart';

/// Asks what of the document is to be printed, or made a PDF file of
/// with [export]: the text or its formatted page, [initial] being
/// offered. Gives null when the user cancels.
///
/// The paper of a PDF file and whether the pages have a foot are kept
/// in [settings] for the next time. A printer's paper is chosen in the
/// system's own dialog, which follows.
Future<PrintContent?> showPrintDialog(
  BuildContext context, {
  required bool export,
  required PrintContent initial,
  required Settings settings,
}) => showDialog<PrintContent>(
  context: context,
  builder: (context) =>
      PrintDialog(export: export, initial: initial, settings: settings),
);

class PrintDialog extends StatefulWidget {
  const PrintDialog({
    super.key,
    required this.export,
    required this.initial,
    required this.settings,
  });

  final bool export;
  final PrintContent initial;
  final Settings settings;

  @override
  State<PrintDialog> createState() => _PrintDialogState();
}

class _PrintDialogState extends State<PrintDialog> {
  late var _content = widget.initial;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final settings = widget.settings;
    return AlertDialog(
      title: Text(
        widget.export ? l.exportTitle : l.printTitle,
        textAlign: TextAlign.center,
      ),
      contentPadding: const EdgeInsets.fromLTRB(32, 20, 32, 8),
      content: SizedBox(
        width: 380,
        child: ListenableBuilder(
          listenable: settings,
          builder: (context, _) => SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 24,
              children: [
                FormSection(
                  title: l.printContent,
                  child: Choice<PrintContent>(
                    key: const Key('print-content'),
                    options: {
                      PrintContent.text: l.printText,
                      PrintContent.preview: l.printPreview,
                    },
                    icons: const {
                      PrintContent.text: Icons.edit_outlined,
                      PrintContent.preview: Icons.visibility_outlined,
                    },
                    selected: _content,
                    onSelected: (content) => setState(() => _content = content),
                  ),
                ),
                if (widget.export)
                  FormSection(
                    title: l.printPaper,
                    child: Choice<Paper>(
                      key: const Key('print-paper'),
                      options: {
                        for (final paper in Paper.values) paper: paper.label(l),
                      },
                      selected:
                          settings.paper ??
                          Paper.usualIn(
                            WidgetsBinding.instance.platformDispatcher.locale,
                          ),
                      onSelected: (paper) => settings.paper = paper,
                    ),
                  ),
                CheckboxListTile(
                  key: const Key('print-footer'),
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(l.printFooter),
                  value: settings.pageFooter,
                  onChanged: (value) => settings.pageFooter = value ?? true,
                ),
              ],
            ),
          ),
        ),
      ),
      actionsAlignment: MainAxisAlignment.center,
      actionsPadding: const EdgeInsets.fromLTRB(32, 12, 32, 24),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(
          autofocus: true,
          onPressed: () => Navigator.pop(context, _content),
          child: Text(widget.export ? l.exportAction : l.printAction),
        ),
      ],
    );
  }
}
