import 'package:material_ui/material_ui.dart';

import '../../core/widgets/load_error_view.dart';

/// The Tasks tab: [child], or an error in its place if tasks didn't load.
class TasksTab extends StatelessWidget {
  final bool tasksFailed;
  final bool tagsFailed;
  final Future<void> Function() onRetryTasks;
  final VoidCallback onRetryTags;
  final Widget child;

  const TasksTab({
    super.key,
    required this.tasksFailed,
    required this.tagsFailed,
    required this.onRetryTasks,
    required this.onRetryTags,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    if (tasksFailed) {
      return LoadErrorView(
        title: "Couldn't load your tasks",
        onRetry: onRetryTasks,
      );
    }

    // Tasks still work without tags, so only warn about those.
    return Column(
      children: [
        if (tagsFailed)
          SafeArea(
            bottom: false,
            child: LoadErrorBanner(
              message: "Couldn't load your tags.",
              onRetry: onRetryTags,
            ),
          ),
        Expanded(
          // Keeps the screen's state when the banner comes and goes.
          key: const ValueKey('tasks-screen'),
          child: MediaQuery.removePadding(
            context: context,
            removeTop: tagsFailed,
            child: child,
          ),
        ),
      ],
    );
  }
}
