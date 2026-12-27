import 'dart:io';

import 'package:flutter/material.dart';

import '../services/notes_db.dart';
import '../services/notes_exporter.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({
    super.key,
    required this.db,
    required this.themeMode,
    required this.onThemeChanged,
    this.autoExport = false,
  });

  final NotesDb db;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeChanged;
  final bool autoExport;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late ThemeMode _mode;
  int _noteCount = 0;
  bool _exporting = false;
  String? _exportPath;
  String? _exportError;

  @override
  void initState() {
    super.initState();
    _mode = widget.themeMode;
    _loadCount();
    if (widget.autoExport) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _export();
      });
    }
  }

  Future<void> _loadCount() async {
    final count = await widget.db.count();
    if (mounted) setState(() => _noteCount = count);
  }

  Future<void> _export() async {
    if (_exporting) return;
    setState(() {
      _exporting = true;
      _exportError = null;
    });
    try {
      final notes = await widget.db.query();
      final file = await NotesExporter.export(notes);
      if (!mounted) return;
      setState(() {
        _exporting = false;
        _exportPath = file.path;
        _noteCount = notes.length;
      });
    } on FileSystemException catch (e) {
      if (!mounted) return;
      setState(() {
        _exporting = false;
        _exportError =
            '写文件失败：${e.message}${e.path == null ? '' : '（${e.path}）'}';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _exporting = false;
        _exportError = '$e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('设置与数据')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: <Widget>[
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        '外观 · 主题记忆',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '主题模式写入 shared_preferences；重启后先读回，缺失或损坏时回退到“跟随系统”。',
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: colors.onSurfaceVariant),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<ThemeMode>(
                          segments: const <ButtonSegment<ThemeMode>>[
                            ButtonSegment<ThemeMode>(
                              value: ThemeMode.system,
                              label: Text('跟随系统'),
                              icon: Icon(Icons.brightness_auto_rounded),
                            ),
                            ButtonSegment<ThemeMode>(
                              value: ThemeMode.light,
                              label: Text('浅色'),
                              icon: Icon(Icons.light_mode_outlined),
                            ),
                            ButtonSegment<ThemeMode>(
                              value: ThemeMode.dark,
                              label: Text('深色'),
                              icon: Icon(Icons.dark_mode_outlined),
                            ),
                          ],
                          selected: <ThemeMode>{_mode},
                          onSelectionChanged: (selection) {
                            final mode = selection.first;
                            setState(() => _mode = mode);
                            widget.onThemeChanged(mode);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        '数据 · 导出 JSON',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '当前数据库中共有 $_noteCount 条笔记。导出会把全部笔记写成 JSON 快照；'
                        '优先写入应用文档目录，不可写时自动降级到应用支持目录或当前目录。',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        key: const Key('exportButton'),
                        onPressed: _exporting ? null : _export,
                        icon: const Icon(Icons.file_download_outlined),
                        label: Text(_exporting ? '正在导出…' : '导出全部笔记（JSON）'),
                      ),
                      if (_exportPath != null) ...<Widget>[
                        const SizedBox(height: 16),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: colors.surfaceContainerHigh,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  Icon(
                                    Icons.check_circle_rounded,
                                    color: colors.primary,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  const Text('导出成功'),
                                ],
                              ),
                              const SizedBox(height: 8),
                              SelectableText(
                                _exportPath!,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (_exportError != null) ...<Widget>[
                        const SizedBox(height: 12),
                        Text(
                          _exportError!,
                          style: TextStyle(color: colors.error),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Card(
                margin: EdgeInsets.zero,
                color: colors.surfaceContainerHigh,
                child: const Padding(
                  padding: EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        '关于数据',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      SizedBox(height: 8),
                      Text(
                        '本应用是课程作业十 local_store 的落地实现：主题与少量配置使用 '
                        'shared_preferences，结构化笔记使用 sqflite，导出使用文件通道。'
                        '界面原型来自仓库中的“静记”高保真稿；笔记内容为教学示例虚构数据，'
                        '全部保存在本机，不上传网络。',
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
