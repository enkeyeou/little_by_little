import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../core/utils/insights_math.dart';

/// One bar per day, as tall as the share of that day's habits that were met.
class DailyCompletionChart extends StatelessWidget {
  final List<DayStat> stats;
  final DateTime today;

  const DailyCompletionChart({
    super.key,
    required this.stats,
    required this.today,
  });

  static const double _barAreaHeight = 120;
  static const _weekdayInitials = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  String _label(int index, DateTime day) {
    if (stats.length <= 7) return _weekdayInitials[day.weekday - 1];
    final isMarker = index % 5 == 0 || index == stats.length - 1;
    return isMarker ? '${day.day}' : '';
  }

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.of(context).disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 450);
    final end = DateTime(today.year, today.month, today.day);

    return Semantics(
      container: true,
      label: 'Daily completion for the last ${stats.length} days',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final count = stats.length;
          final minGap = count <= 7 ? 10.0 : 3.0;
          final barWidth =
              ((constraints.maxWidth - minGap * (count - 1)) / count).clamp(
                2.0,
                48.0,
              );

          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < count; i++)
                _buildColumn(
                  context,
                  stat: stats[i],
                  label: _label(i, stats[i].day),
                  isToday: stats[i].day == end,
                  barWidth: barWidth,
                  duration: duration,
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildColumn(
    BuildContext context, {
    required DayStat stat,
    required String label,
    required bool isToday,
    required double barWidth,
    required Duration duration,
  }) {
    final rate = stat.rate;
    final double height;
    final Color color;

    if (rate == null) {
      height = 3;
      color = context.colors.border.withValues(alpha: 0.6);
    } else if (rate == 0) {
      height = 4;
      color = context.colors.border;
    } else {
      height = math.max(6.0, _barAreaHeight * rate);
      color = stat.outcome.isComplete
          ? context.colors.primary
          : context.colors.primary.withValues(alpha: 0.5);
    }

    return SizedBox(
      width: barWidth,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: _barAreaHeight,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(end: height),
                duration: duration,
                curve: Curves.easeOutCubic,
                builder: (context, value, _) => Container(
                  width: barWidth,
                  height: value,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(barWidth > 10 ? 6 : 2),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 14,
            child: OverflowBox(
              minWidth: 0,
              maxWidth: 32,
              child: Text(
                label,
                softWrap: false,
                style: TextStyle(
                  color: isToday
                      ? context.colors.primary
                      : context.colors.textMuted,
                  fontSize: 12,
                  fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
