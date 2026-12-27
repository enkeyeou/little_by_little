import 'package:flutter/foundation.dart';

/// Shared by the controllers that load saved data for the app shell.
///
/// Loading records a failure for the screen to show. Saving throws, so the
/// caller can say what went wrong.
abstract class DataController extends ChangeNotifier {
  bool _disposed = false;

  /// Whether the last load failed.
  bool failed = false;

  /// A save can finish after the app shell is gone.
  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  @protected
  void markFailed(String what, Object error, StackTrace stackTrace) {
    debugPrint('Failed to load $what: $error');
    debugPrintStack(stackTrace: stackTrace);
    failed = true;
    notifyListeners();
  }
}
