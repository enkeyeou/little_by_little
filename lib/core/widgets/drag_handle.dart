import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';

/// The grip that marks a row as draggable.
///
/// Tapping it does nothing, so a missed drag never opens or completes the row.
class DragHandle extends StatelessWidget {
  const DragHandle({super.key});

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.grab,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: () {},
        child: const SizedBox(
          width: 28,
          height: 48,
          child: Icon(
            Icons.drag_indicator_rounded,
            size: 20,
            color: AppColors.textMuted,
          ),
        ),
      ),
    );
  }
}
