import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/day_labels.dart';
import '../../../habits/domain/habit_outcome_calculator.dart';
import '../../../habits/domain/models/habit_icon.dart';
import '../../domain/entry_amount.dart';

/// One day in the history timeline: a summary plus each habit's status.
class HistoryDayCard extends StatelessWidget {
  final DateTime day;
  final DateTime today;
  final List<HabitDayEntry> entries;

  /// Called when a habit row is tapped, to review or edit that day.
  final void Function(HabitDayEntry entry)? onEntryTap;

  const HistoryDayCard({
    super.key,
    required this.day,
    required this.today,
    required this.entries,
    this.onEntryTap,
  });

  bool get _isToday => describeDay(day, today: today) == 'Today';

  @override
  Widget build(BuildContext context) {
    final due = entries.where((entry) => entry.isDue).length;
    final met = entries.where((entry) => entry.isDue && entry.isDone).length;
    final allDone = due > 0 && met == due;

    // Done habits first; each group keeps its original order.
    final ordered = [
      ...entries.where((entry) => entry.isDone),
      ...entries.where((entry) => !entry.isDone),
    ];

    final summary = due == 0 ? '${entries.length} done' : '$met / $due';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: allDone
            ? AppColors.primary.withValues(alpha: 0.06)
            : AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: allDone
              ? AppColors.primary.withValues(alpha: 0.35)
              : AppColors.border,
        ),
      ),
      // Lets the rows below show a tap ripple on top of the card colour.
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      describeDay(day, today: today),
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (allDone) ...[
                    const Icon(
                      Icons.check_circle_rounded,
                      size: 16,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    summary,
                    style: TextStyle(
                      color: allDone
                          ? AppColors.primary
                          : AppColors.textSecondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            for (final entry in ordered)
              _EntryRow(
                entry: entry,
                isToday: _isToday,
                onTap: onEntryTap == null ? null : () => onEntryTap!(entry),
              ),
          ],
        ),
      ),
    );
  }
}

class _EntryRow extends StatelessWidget {
  final HabitDayEntry entry;
  final bool isToday;
  final VoidCallback? onTap;

  const _EntryRow({
    required this.entry,
    required this.isToday,
    required this.onTap,
  });

  String get _status {
    if (entry.isDone) return 'Done';
    return isToday ? 'Still to do' : 'Not done';
  }

  @override
  Widget build(BuildContext context) {
    final habit = entry.habit;
    final amount = describeEntryAmount(entry.rules, entry.count);

    return Semantics(
      button: onTap != null,
      label: amount == null
          ? '${habit.name}: $_status'
          : '${habit.name}: $amount, $_status',
      hint: onTap == null ? null : 'Opens this day so you can edit it',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 46),
          child: Row(
            children: [
              Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: habit.color.withValues(
                    alpha: entry.isDone ? 0.15 : 0.08,
                  ),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(
                  HabitIconCatalog.getByKey(habit.iconKey).icon,
                  size: 16,
                  color: entry.isDone
                      ? habit.color
                      : habit.color.withValues(alpha: 0.5),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  habit.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: entry.isDone
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                    fontSize: 14,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (amount != null) ...[
                Text(
                  amount,
                  style: TextStyle(
                    color: entry.isDone
                        ? AppColors.primary
                        : AppColors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 6),
              ],
              if (entry.isDone)
                const Icon(
                  Icons.check_circle_rounded,
                  size: 20,
                  color: AppColors.primary,
                )
              else if (amount == null)
                Text(
                  _status,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                  ),
                ),
              if (onTap != null) ...[
                const SizedBox(width: 4),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: AppColors.textMuted,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
