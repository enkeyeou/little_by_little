import 'package:material_ui/material_ui.dart';

/// The "Your habits" title and the add button.
class HabitsSectionHeader extends StatelessWidget {
  final VoidCallback? onAddHabit;

  const HabitsSectionHeader({super.key, this.onAddHabit});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            'Your habits',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        // Quiet on purpose: ticking habits off is the main thing to do here.
        if (onAddHabit != null)
          TextButton.icon(
            onPressed: onAddHabit,
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Add habit'),
          ),
      ],
    );
  }
}
