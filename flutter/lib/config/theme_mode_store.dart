import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists the user's Light/Dark choice on this device.
///
/// There is deliberately no `ThemeMode.system` value: DALOY always starts in
/// Light mode, and Dark mode is only reachable through the Settings switch.
class ThemeModeStore {
  static const String _key = 'appearance_theme_mode';
  static const String _lightValue = 'light';
  static const String _darkValue = 'dark';

  final SharedPreferences? _preferences;

  const ThemeModeStore(this._preferences);

  /// Fallback used by tests and when platform storage is unavailable.
  const ThemeModeStore.inMemory() : _preferences = null;

  ThemeMode load() {
    final stored = _preferences?.getString(_key);
    return stored == _darkValue ? ThemeMode.dark : ThemeMode.light;
  }

  Future<void> save(ThemeMode mode) async {
    final preferences = _preferences;
    if (preferences == null) return;
    await preferences.setString(
      _key,
      mode == ThemeMode.dark ? _darkValue : _lightValue,
    );
  }
}

/// Replaced in `main.dart` with a store backed by `SharedPreferences`.
final themeModeStoreProvider = Provider<ThemeModeStore>(
  (ref) => const ThemeModeStore.inMemory(),
);

final themeModeProvider = NotifierProvider<ThemeModeController, ThemeMode>(
  ThemeModeController.new,
);

class ThemeModeController extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ref.read(themeModeStoreProvider).load();

  Future<void> setMode(ThemeMode mode) async {
    final next = mode == ThemeMode.dark ? ThemeMode.dark : ThemeMode.light;
    if (state == next) return;
    state = next;
    await ref.read(themeModeStoreProvider).save(next);
  }
}
