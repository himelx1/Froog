import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/toolbar_settings.dart';

class SettingsController extends ChangeNotifier {
  static const String _prefsKey = 'froog_toolbar_settings_v1';

  ToolbarSettings _settings = const ToolbarSettings();
  ToolbarSettings get settings => _settings;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw != null && raw.isNotEmpty) {
        _settings = ToolbarSettings.fromJson(
          jsonDecode(raw) as Map<String, dynamic>,
        );
        notifyListeners();
      }
    } catch (_) {
      // Fall back to defaults cleanly.
    }
  }

  Future<void> update(ToolbarSettings next) async {
    _settings = next;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, jsonEncode(next.toJson()));
    } catch (_) {}
  }

  Future<void> resetToDefaults() => update(const ToolbarSettings());
}
