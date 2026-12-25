import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../habits/domain/models/habit.dart';
import '../../../habits/domain/models/habit_icon.dart';

/// A single habit row on the home screen.
///
/// Fixed-height so the list can animate rows into their new positions when
/// a habit is completed (see HomeScreen's habit list).
class HomeHabitTile extends StatelessWidget {
  static const double height = 80;

  final Habit habit;
  final String? subtitle;
  final bool isDone;
  final int displayCount;
  final bool canDecrement;
  final VoidCallback onTap;
  final VoidCallback onToggle;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;

  /// Shown at the end of the row when the habit can be dragged.
  final Widget? dragHandle;

  const HomeHabitTile({
    super.key,
    required this.habit,
    required this.subtitle,
    required this.isDone,
    required this.displayCount,
    required this.canDecrement,
    required this.onTap,
    required this.onToggle,
    required this.onIncrement,
    required this.onDecrement,
    this.dragHandle,
  });

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.of(context).disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 250);

    return AnimatedContainer(
      duration: duration,
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        color: isDone
            ? AppColors.primary.withValues(alpha: 0.06)
            : AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDone
              ? AppColors.primary.withValues(alpha: 0.35)
              : AppColors.border,
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                _buildIcon(duration),
                const SizedBox(width: 14),
                Expanded(child: _buildText(duration)),
                const SizedBox(width: 8),
                if (habit.trackingType == TrackingType.counter)
                  _buildCounter(duration)
                else
                  _buildCheck(duration),
                ?dragHandle,
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIcon(Duration duration) {
    return AnimatedOpacity(
      duration: duration,
      opacity: isDone ? 0.55 : 1,
      child: Container(
        width: 48,
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: habit.color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Icon(
          HabitIconCatalog.getByKey(habit.iconKey).icon,
          color: habit.color,
          size: 24,
        ),
      ),
    );
  }

  Widget _buildText(Duration duration) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedDefaultTextStyle(
          duration: duration,
          style: TextStyle(
            color: isDone ? AppColors.textMuted : AppColors.textPrimary,
            fontWeight: FontWeight.w600,
            fontSize: 15,
            decoration: isDone ? TextDecoration.lineThrough : null,
            decorationColor: AppColors.textMuted,
            decorationThickness: 2,
          ),
          child: Text(habit.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(
            subtitle!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: isDone ? AppColors.primaryMuted : AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildCheck(Duration duration) {
    return Semantics(
      button: true,
      label: isDone ? 'Mark as incomplete' : 'Mark as complete',
      child: GestureDetector(
        key: ValueKey('toggle-${habit.id}'),
        behavior: HitTestBehavior.opaque,
        onTap: onToggle,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Center(
            child: AnimatedContainer(
              duration: duration,
              curve: Curves.easeOut,
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isDone ? AppColors.primary : Colors.transparent,
                border: Border.all(
                  color: isDone ? AppColors.primary : AppColors.textMuted,
                  width: 2,
                ),
              ),
              child: AnimatedOpacity(
                duration: duration,
                opacity: isDone ? 1 : 0,
                child: const Icon(
                  Icons.check_rounded,
                  size: 18,
                  color: AppColors.background,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCounter(Duration duration) {
    return AnimatedContainer(
      duration: duration,
      padding: const EdgeInsets.symmetric(horizontal: 2),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _CounterButton(
            icon: Icons.remove_rounded,
            tooltip: 'Decrease',
            color: AppColors.textSecondary,
            onPressed: canDecrement ? onDecrement : null,
          ),
          SizedBox(
            width: 24,
            child: Text(
              '$displayCount',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: isDone ? AppColors.primary : AppColors.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
            ),
          ),
          _CounterButton(
            icon: Icons.add_rounded,
            tooltip: 'Increase',
            color: AppColors.primary,
            onPressed: onIncrement,
          ),
        ],
      ),
    );
  }
}

class _CounterButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final Color color;
  final VoidCallback? onPressed;

  const _CounterButton({
    required this.icon,
    required this.tooltip,
    required this.color,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      icon: Icon(icon),
      iconSize: 20,
      color: color,
      disabledColor: AppColors.textMuted.withValues(alpha: 0.5),
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
    );
  }
}
