import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_palette.dart';
import '../../domain/models/habit_icon.dart';

/// The icon grid on the habit form.
class HabitIconPicker extends StatelessWidget {
  static const _columns = 6;
  static const _spacing = 6.0;

  final String selectedKey;
  final Color selectedColor;
  final ValueChanged<String> onSelected;

  const HabitIconPicker({
    super.key,
    required this.selectedKey,
    required this.selectedColor,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: _columns,
      mainAxisSpacing: _spacing,
      crossAxisSpacing: _spacing,
      padding: EdgeInsets.zero,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: HabitIconCatalog.icons.map((habitIcon) {
        final isSelected = selectedKey == habitIcon.key;

        return Tooltip(
          message: habitIcon.label,
          child: Semantics(
            button: true,
            selected: isSelected,
            child: Material(
              key: ValueKey('habit-icon-${habitIcon.key}'),
              color: isSelected
                  ? selectedColor.withValues(alpha: 0.15)
                  : context.colors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: isSelected ? selectedColor : context.colors.border,
                ),
              ),
              child: InkWell(
                customBorder: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                onTap: () => onSelected(habitIcon.key),
                child: Icon(
                  habitIcon.icon,
                  size: 22,
                  color: isSelected
                      ? selectedColor
                      : context.colors.textSecondary,
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

/// The color swatches on the habit form.
class HabitColorPicker extends StatelessWidget {
  static const List<Color> palette = [
    AppColors.primary,
    Color(0xFF80B8CF),
    Color(0xFF9B91D4),
    Color(0xFFE5A0B5),
    Color(0xFFE8BE78),
    Color(0xFFDA9178),
    Color(0xFF9BA7B8),
  ];

  final Color selectedColor;

  final ValueChanged<Color> onSelected;

  const HabitColorPicker({
    super.key,
    required this.selectedColor,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: palette.map((color) {
        final isSelected = selectedColor == color;

        return Semantics(
          button: true,
          selected: isSelected,
          label: 'Color ${palette.indexOf(color) + 1} of ${palette.length}',
          child: InkWell(
            key: ValueKey('habit-color-${color.toARGB32()}'),
            onTap: () => onSelected(color),
            customBorder: const CircleBorder(),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected
                      ? context.colors.textPrimary
                      : Colors.transparent,
                  width: 2.5,
                ),
              ),
              child: isSelected
                  ? Icon(
                      Icons.check_rounded,
                      color: context.colors.background,
                      size: 18,
                    )
                  : null,
            ),
          ),
        );
      }).toList(),
    );
  }
}
