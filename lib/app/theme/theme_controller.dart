import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The chosen theme, remembered between launches.
///
/// Dark until the person picks otherwise, which is how the app has always
/// looked.
class ThemeController extends ValueNotifier<ThemeMode> {
  static const _key = 'theme_mode';

  ThemeController() : super(ThemeMode.dark);

  Future<void> load() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final saved = preferences.getString(_key);
      value = ThemeMode.values.asNameMap()[saved] ?? value;
    } catch (error) {
      // The app works fine with the default.
      debugPrint('Failed to load the theme: $error');
    }
  }

  Future<void> select(ThemeMode mode) async {
    value = mode;
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(_key, mode.name);
    } catch (error) {
      debugPrint('Failed to save the theme: $error');
    }
  }
}
