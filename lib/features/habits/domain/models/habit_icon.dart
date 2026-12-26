import 'package:material_ui/material_ui.dart';

class HabitIcon {
  final String key;
  final IconData icon;

  /// Line version of [icon], used by the icon picker on the habit form.
  final IconData outlinedIcon;
  final String label;

  const HabitIcon({
    required this.key,
    required this.icon,
    required this.outlinedIcon,
    required this.label,
  });
}

class HabitIconCatalog {
  static const List<HabitIcon> icons = [
    HabitIcon(
      key: 'sprout',
      icon: Icons.eco,
      outlinedIcon: Icons.eco_outlined,
      label: 'Growth',
    ),
    HabitIcon(
      key: 'book',
      icon: Icons.menu_book,
      outlinedIcon: Icons.menu_book_outlined,
      label: 'Reading',
    ),
    HabitIcon(
      key: 'water',
      icon: Icons.water_drop,
      outlinedIcon: Icons.water_drop_outlined,
      label: 'Water',
    ),
    HabitIcon(
      key: 'running',
      icon: Icons.directions_run,
      outlinedIcon: Icons.directions_run,
      label: 'Running',
    ),
    HabitIcon(
      key: 'meditation',
      icon: Icons.self_improvement,
      outlinedIcon: Icons.self_improvement,
      label: 'Meditation',
    ),
    HabitIcon(
      key: 'fitness',
      icon: Icons.fitness_center,
      outlinedIcon: Icons.fitness_center,
      label: 'Fitness',
    ),
    HabitIcon(
      key: 'art',
      icon: Icons.palette,
      outlinedIcon: Icons.palette_outlined,
      label: 'Art',
    ),
    HabitIcon(
      key: 'sleep',
      icon: Icons.bedtime,
      outlinedIcon: Icons.bedtime_outlined,
      label: 'Sleep',
    ),
    HabitIcon(
      key: 'writing',
      icon: Icons.edit,
      outlinedIcon: Icons.edit_outlined,
      label: 'Writing',
    ),
    HabitIcon(
      key: 'health',
      icon: Icons.favorite,
      outlinedIcon: Icons.favorite_border,
      label: 'Health',
    ),
    HabitIcon(
      key: 'music',
      icon: Icons.music_note,
      outlinedIcon: Icons.music_note,
      label: 'Music',
    ),
    HabitIcon(
      key: 'money',
      icon: Icons.savings,
      outlinedIcon: Icons.savings_outlined,
      label: 'Saving',
    ),
  ];

  static HabitIcon getByKey(String key) {
    return icons.firstWhere(
      (item) => item.key == key,
      orElse: () => icons.first,
    );
  }

  static String keyFromLegacyEmoji(String? emoji) {
    return switch (emoji) {
      '📚' => 'book',
      '💧' => 'water',
      '🏃' => 'running',
      '🧘' => 'meditation',
      '💪' => 'fitness',
      '🎨' => 'art',
      '💤' => 'sleep',
      _ => 'sprout',
    };
  }
}
