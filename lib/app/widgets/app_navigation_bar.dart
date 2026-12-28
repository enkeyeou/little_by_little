import 'package:material_ui/material_ui.dart';

import '../theme/app_palette.dart';

/// The bottom navigation: a bordered card like the rest of the app, with the
/// current tab highlighted the same way as a selected chip.
class AppNavigationBar extends StatelessWidget {
  static const _tabs = [
    (label: 'Home', icon: Icons.home_outlined, selected: Icons.home_rounded),
    (
      label: 'Tasks',
      icon: Icons.checklist_rounded,
      selected: Icons.checklist_rounded,
    ),
    (
      label: 'Insights',
      icon: Icons.insights_outlined,
      selected: Icons.insights_rounded,
    ),
    (
      label: 'History',
      icon: Icons.history_rounded,
      selected: Icons.history_rounded,
    ),
    (
      label: 'Settings',
      icon: Icons.settings_outlined,
      selected: Icons.settings_rounded,
    ),
  ];

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const AppNavigationBar({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
        child: Material(
          color: context.colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: context.colors.border),
          ),
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Row(
              children: [
                for (final (index, tab) in _tabs.indexed)
                  Expanded(
                    child: _Tab(
                      label: tab.label,
                      icon: index == selectedIndex ? tab.selected : tab.icon,
                      isSelected: index == selectedIndex,
                      onTap: () => onSelected(index),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _Tab({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = isSelected
        ? context.colors.primary
        : context.colors.textSecondary;
    final radius = BorderRadius.circular(20);
    final duration = MediaQuery.of(context).disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 200);

    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: isSelected,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: AnimatedContainer(
            duration: duration,
            constraints: const BoxConstraints(minHeight: 52),
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
            decoration: BoxDecoration(
              color: context.colors.primary.withValues(
                alpha: isSelected ? 0.15 : 0,
              ),
              borderRadius: radius,
              border: Border.all(
                color: context.colors.primary.withValues(
                  alpha: isSelected ? 1 : 0,
                ),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 22, color: color),
                const SizedBox(height: 3),
                // Shrinks rather than clips on narrow screens or large text.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: TextStyle(
                      color: color,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
