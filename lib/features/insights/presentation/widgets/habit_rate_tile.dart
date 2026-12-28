import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../habits/domain/habit_outcome_calculator.dart';
import '../../../habits/domain/models/habit_icon.dart';

/// One habit's performance over the selected range.
class HabitRateTile extends StatelessWidget {
  final HabitRangeStat stat;

  const HabitRateTile({super.key, required this.stat});

  String get _trailing =>
      stat.hasRate ? '${(stat.rate * 100).round()}%' : '${stat.met}';

  String get _caption {
    if (stat.hasRate) {
      if (stat.due == 0) return 'Nothing due yet';
      return '${stat.met} of ${stat.due} days';
    }
    return stat.met == 1 ? '1 session' : '${stat.met} sessions';
  }

  @override
  Widget build(BuildContext context) {
    final habit = stat.habit;

    return Semantics(
      label: '${habit.name}: $_caption',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: habit.color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    HabitIconCatalog.getByKey(habit.iconKey).icon,
                    color: habit.color,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        habit.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: context.colors.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _caption,
                        style: TextStyle(
                          color: context.colors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  _trailing,
                  style: TextStyle(
                    color: context.colors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            if (stat.hasRate && stat.due > 0) ...[
              const SizedBox(height: 12),
              TweenAnimationBuilder<double>(
                tween: Tween<double>(end: stat.rate),
                duration: MediaQuery.of(context).disableAnimations
                    ? Duration.zero
                    : const Duration(milliseconds: 450),
                curve: Curves.easeOutCubic,
                builder: (context, value, _) => LinearProgressIndicator(
                  value: value,
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(8),
                  backgroundColor: context.colors.surfaceElevated,
                  color: habit.color,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
