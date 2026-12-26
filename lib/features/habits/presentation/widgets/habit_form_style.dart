import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';

/// Shared pieces of the habit form, styled like the task form.

/// The label above a form control.
class HabitFieldLabel extends StatelessWidget {
  final String text;

  const HabitFieldLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text,
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

InputDecoration habitInputDecoration({
  required String hintText,
  String? errorText,
}) {
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: const BorderSide(color: AppColors.border),
  );

  return InputDecoration(
    hintText: hintText,
    errorText: errorText,
    filled: true,
    fillColor: AppColors.surface,
    border: border,
    enabledBorder: border,
  );
}

/// A full-width choice between a few short options.
class HabitSegmentedButton extends StatelessWidget {
  final List<String> options;
  final String selected;
  final ValueChanged<String> onSelected;

  const HabitSegmentedButton({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: SegmentedButton<String>(
        segments: [
          for (final option in options)
            ButtonSegment(value: option, label: Text(option)),
        ],
        selected: {selected},
        showSelectedIcon: false,
        onSelectionChanged: (selection) => onSelected(selection.first),
        style: SegmentedButton.styleFrom(
          foregroundColor: AppColors.textSecondary,
          selectedForegroundColor: AppColors.primary,
          selectedBackgroundColor: AppColors.primary.withValues(alpha: 0.15),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
    );
  }
}

/// A pill-shaped option, matching the tag filters on the tasks screen.
class HabitChoiceChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const HabitChoiceChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(18);

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected
            ? AppColors.primary.withValues(alpha: 0.15)
            : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              // Centers the label without stretching the chip.
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: Text(
                  label,
                  style: TextStyle(
                    color: selected
                        ? AppColors.primary
                        : AppColors.textSecondary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A number with minus and plus buttons, laid out like the task form's date row.
class HabitStepperTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  /// Null when the value is already at its lowest.
  final VoidCallback? onDecrease;

  /// Null when the value is already at its highest.
  final VoidCallback? onIncrease;

  const HabitStepperTile({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.onDecrease,
    required this.onIncrease,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onDecrease,
            tooltip: 'Decrease',
            icon: const Icon(Icons.remove_rounded),
          ),
          IconButton(
            onPressed: onIncrease,
            tooltip: 'Increase',
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
    );
  }
}
