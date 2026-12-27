import 'dart:io';

import 'package:flutter/material.dart';

import 'pages/home_page.dart';
import 'pages/settings_page.dart';
import 'services/notes_db.dart';
import 'services/theme_store.dart';

String _argValue(List<String> args, String key) {
  final prefix = '--$key=';
  for (final arg in args) {
    if (arg.startsWith(prefix)) return arg.substring(prefix.length);
  }
  return '';
}

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  var demo = _argValue(args, 'demo');
  if (demo.isEmpty) demo = Platform.environment['APP_DEMO'] ?? '';
  if (demo == 'theme_dark') {
    try {
      await const ThemeStore().save(ThemeMode.dark);
    } catch (e) {
      debugPrint('主题验收写入失败（截图将继续展示深色）：$e');
    }
  } else if (demo == 'theme_light') {
    try {
      await const ThemeStore().save(ThemeMode.light);
    } catch (e) {
      debugPrint('主题验收写入失败（截图将继续展示浅色）：$e');
    }
  }

  final db = NotesDb();
  if (demo.isNotEmpty) {
    // 验收模式在空库时写入明确标注的示例数据。
    await db.seedDemoIfEmpty();
  }
  final initialTheme = demo == 'theme_dark'
      ? ThemeMode.dark
      : demo == 'theme_light'
      ? ThemeMode.light
      : null;
  runApp(QuietNoteApp(db: db, demo: demo, initialTheme: initialTheme));
}

class QuietNoteApp extends StatefulWidget {
  const QuietNoteApp({
    super.key,
    required this.db,
    this.demo = '',
    this.initialTheme,
  });

  final NotesDb db;
  final String demo;
  final ThemeMode? initialTheme;

  @override
  State<QuietNoteApp> createState() => _QuietNoteAppState();
}

class _QuietNoteAppState extends State<QuietNoteApp> {
  final ThemeStore _themeStore = const ThemeStore();
  ThemeMode _themeMode = ThemeMode.system;

  @override
  void initState() {
    super.initState();
    final forced = widget.initialTheme;
    if (forced != null) {
      _themeMode = forced;
    } else {
      _loadTheme();
    }
  }

  Future<void> _loadTheme() async {
    final mode = await _themeStore.load();
    if (!mounted) return;
    setState(() => _themeMode = mode);
  }

  Future<void> _setTheme(ThemeMode mode) async {
    setState(() => _themeMode = mode);
    try {
      await _themeStore.save(mode);
    } catch (e) {
      debugPrint('主题保存失败：$e');
    }
  }

  Widget _home() {
    final demo = widget.demo;
    final isSettings =
        demo == 'settings' ||
        demo == 'export' ||
        demo == 'theme_dark' ||
        demo == 'theme_light';
    if (isSettings) {
      return SettingsPage(
        db: widget.db,
        themeMode: _themeMode,
        onThemeChanged: _setTheme,
        autoExport: demo == 'export',
      );
    }
    return HomePage(
      db: widget.db,
      themeMode: _themeMode,
      onThemeChanged: _setTheme,
      demo: demo,
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '静记',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true),
      darkTheme: ThemeData(useMaterial3: true, brightness: Brightness.dark),
      themeMode: _themeMode,
      home: _home(),
    );
  }
}
