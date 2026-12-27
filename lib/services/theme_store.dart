import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 主题记忆：shared_preferences 只保存极少量键值，不把笔记塞进来。
class ThemeStore {
  const ThemeStore();

  static const String key = 'quiet_note.theme_mode';

  /// 读取失败或从未保存过都回退到 ThemeMode.system，保证首启可用。
  Future<ThemeMode> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(key);
      if (raw == null) return ThemeMode.system;
      return ThemeMode.values.firstWhere(
        (mode) => mode.name == raw,
        orElse: () => ThemeMode.system,
      );
    } catch (_) {
      return ThemeMode.system;
    }
  }

  Future<void> save(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, mode.name);
  }
}
