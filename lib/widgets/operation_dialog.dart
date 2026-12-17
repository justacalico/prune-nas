import 'package:flutter/material.dart';

import '../generated/l10n/app_localizations.dart';

class OperationField {
  final String key;
  final String label;
  final String initialValue;
  final bool obscure;

  const OperationField(
    this.key,
    this.label, {
    this.initialValue = '',
    this.obscure = false,
  });
}

Future<Map<String, String>?> showOperationDialog({
  required BuildContext context,
  required String title,
  required List<OperationField> fields,
}) {
  return showDialog<Map<String, String>>(
    context: context,
    builder: (dialogContext) => OperationDialog(title: title, fields: fields),
  );
}

Future<bool> showDestructiveConfirmDialog({
  required BuildContext context,
  required String body,
}) async {
  final l10n = AppLocalizations.of(context)!;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(l10n.confirmDestructiveTitle),
      content: Text(body),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(dialogContext).colorScheme.error,
            foregroundColor: Theme.of(dialogContext).colorScheme.onError,
          ),
          onPressed: () => Navigator.pop(dialogContext, true),
          child: Text(l10n.continueAction),
        ),
      ],
    ),
  );
  return confirmed == true;
}

class OperationDialog extends StatefulWidget {
  final String title;
  final List<OperationField> fields;

  const OperationDialog({super.key, required this.title, required this.fields});

  @override
  State<OperationDialog> createState() => OperationDialogState();
}

class OperationDialogState extends State<OperationDialog> {
  late final controllers = {
    for (final field in widget.fields)
      field.key: TextEditingController(text: field.initialValue),
  };

  @override
  void dispose() {
    for (final controller in controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final field in widget.fields) ...[
              TextField(
                controller: controllers[field.key],
                obscureText: field.obscure,
                decoration: InputDecoration(labelText: field.label),
              ),
              const SizedBox(height: 12),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, {
            for (final field in widget.fields)
              field.key: controllers[field.key]!.text,
          }),
          child: Text(l10n.save),
        ),
      ],
    );
  }
}
