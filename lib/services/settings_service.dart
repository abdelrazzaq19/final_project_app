import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App-wide user preferences, persisted on the device.
///
/// Loaded once at startup so the first frame already uses the right theme
/// instead of flashing light mode before switching to dark.
class SettingsService extends ChangeNotifier {
  static const _kThemeMode = 'settings.themeMode';
  static const _kReadReceipts = 'settings.readReceipts';
  static const _kShowOnlineStatus = 'settings.showOnlineStatus';
  static const _kFavorites = 'settings.favorites';

  final SharedPreferences _prefs;

  SettingsService(this._prefs);

  static Future<SettingsService> load() async {
    return SettingsService(await SharedPreferences.getInstance());
  }

  ThemeMode get themeMode {
    switch (_prefs.getString(_kThemeMode)) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    await _prefs.setString(_kThemeMode, mode.name);
    notifyListeners();
  }

  bool get readReceipts => _prefs.getBool(_kReadReceipts) ?? true;

  Future<void> setReadReceipts(bool value) async {
    await _prefs.setBool(_kReadReceipts, value);
    notifyListeners();
  }

  bool get showOnlineStatus => _prefs.getBool(_kShowOnlineStatus) ?? true;

  Future<void> setShowOnlineStatus(bool value) async {
    await _prefs.setBool(_kShowOnlineStatus, value);
    notifyListeners();
  }

  /// Locally starred contacts, kept on-device so they survive reinstalls of the
  /// chat SDK session without needing an extra Firestore read on every list.
  Set<String> get favorites =>
      (_prefs.getStringList(_kFavorites) ?? const <String>[]).toSet();

  bool isFavorite(String uid) => favorites.contains(uid);

  Future<void> toggleFavorite(String uid) async {
    final current = favorites;
    if (!current.remove(uid)) current.add(uid);
    await _prefs.setStringList(_kFavorites, current.toList());
    notifyListeners();
  }
}
