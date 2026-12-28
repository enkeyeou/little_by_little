import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_palette.dart';

/// The one "are you sure?" dialog. Completes with true if confirmed.
///
/// [destructive] turns the confirm button red.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool destructive = false,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          style: destructive
              ? FilledButton.styleFrom(
                  backgroundColor: context.colors.danger,
                  foregroundColor: context.colors.background,
                )
              : null,
          child: Text(confirmLabel),
        ),
      ],
    ),
  );

  return confirmed == true;
}
