import 'package:flutter/material.dart';

import '../generated/l10n/app_localizations.dart';

class OperationField {
  final String key;
  final String label;
  final String initialValue;
  final bool obscure;

  const OperationField(this.key, this.label, {this.initialValue = '', this.obscure = false});
}

Future<Map<String, String>?> showOperationDialog({
  required BuildContext context,
  required String title,
  required List<OperationField> fields,
}) async {
  final controllers = {for (final field in fields) field.key: TextEditingController(text: field.initialValue)};
  final result = await showDialog<Map<String, String>>(
    context: context,
    builder: (dialogContext) {
      final l10n = AppLocalizations.of(dialogContext)!;
      return AlertDialog(
        title: Text(title),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final field in fields) ...[
                TextField(controller: controllers[field.key], obscureText: field.obscure, decoration: InputDecoration(labelText: field.label)),
                const SizedBox(height: 12),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: Text(l10n.cancel)),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, {for (final field in fields) field.key: controllers[field.key]!.text}),
            child: Text(l10n.save),
          ),
        ],
      );
    },
  );
  for (final controller in controllers.values) {
    controller.dispose();
  }
  return result;
}
