import 'package:material_ui/material_ui.dart';

/// Shows [message] with a few seconds to take a deletion back.
void showUndoSnackBar(
  ScaffoldMessengerState messenger,
  String message,
  Future<void> Function() restore,
) {
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 6),
        // A snackbar with an action would otherwise stay until dismissed.
        persist: false,
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () async {
            try {
              await restore();
            } catch (error) {
              messenger.showSnackBar(
                const SnackBar(
                  content: Text('Could not undo. Please try again.'),
                ),
              );
            }
          },
        ),
      ),
    );
}
