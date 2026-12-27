import 'package:flutter/material.dart';

import '../models/note.dart';
import '../services/notes_db.dart';
import 'note_editor_page.dart';
import 'settings_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.db,
    required this.themeMode,
    required this.onThemeChanged,
    this.demo = '',
  });

  final NotesDb db;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeChanged;
  final String demo;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final TextEditingController _searchController = TextEditingController();
  List<Note> _notes = <Note>[];
  bool _loading = true;
  String _query = '';
  bool _openedDemoEditor = false;

  @override
  void initState() {
    super.initState();
    _query = widget.demo == 'search_empty' ? '不存在的关键词' : '';
    _searchController.text = _query;
    _load();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if ((widget.demo == 'editor_error' || widget.demo == 'editor_edit') &&
          mounted &&
          !_openedDemoEditor) {
        _openedDemoEditor = true;
        if (widget.demo == 'editor_error') {
          _openEditor(autoValidate: true);
        } else {
          _openFirstForDemo();
        }
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (mounted) setState(() => _loading = true);
    final notes = await widget.db.query(keyword: _query);
    if (!mounted) return;
    setState(() {
      _notes = notes;
      _loading = false;
    });
  }

  Future<void> _openFirstForDemo() async {
    final notes = await widget.db.query();
    if (!mounted || notes.isEmpty) return;
    await _openEditor(note: notes.first);
  }

  Future<void> _openEditor({Note? note, bool autoValidate = false}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => NoteEditorPage(
          db: widget.db,
          initial: note,
          autoValidate: autoValidate,
        ),
      ),
    );
    if (saved == true) await _load();
  }

  Future<void> _openSettings() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => SettingsPage(
          db: widget.db,
          themeMode: widget.themeMode,
          onThemeChanged: widget.onThemeChanged,
          autoExport: widget.demo == 'export',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('静记'),
            Text('本地笔记 · SQLite', style: TextStyle(fontSize: 12)),
          ],
        ),
        actions: <Widget>[
          IconButton(
            tooltip: '设置与数据',
            onPressed: _openSettings,
            icon: const Icon(Icons.settings_outlined),
          ),
          const SizedBox(width: 8),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('addNoteFab'),
        onPressed: () => _openEditor(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('新建笔记'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 980),
          child: Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 8),
                child: SearchBar(
                  key: const Key('searchBar'),
                  controller: _searchController,
                  hintText: '搜索本地笔记',
                  elevation: const WidgetStatePropertyAll<double>(0),
                  leading: const Icon(Icons.search_rounded),
                  trailing: <Widget>[
                    if (_query.isNotEmpty)
                      IconButton(
                        tooltip: '清空搜索',
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                          _load();
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
                  ],
                  onChanged: (value) {
                    setState(() => _query = value);
                    _load();
                  },
                ),
              ),
              Expanded(child: _buildBody(context)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_notes.isEmpty) {
      final searching = _query.trim().isNotEmpty;
      final colors = Theme.of(context).colorScheme;
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                searching ? Icons.search_off_rounded : Icons.note_add_outlined,
                size: 64,
                color: colors.onSurfaceVariant,
              ),
              const SizedBox(height: 16),
              Text(
                searching ? '没有找到相关笔记' : '还没有笔记',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(
                searching ? '换个关键词，或清空搜索看看全部笔记。' : '点右下角“新建笔记”开始记录。',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 20),
              searching
                  ? OutlinedButton.icon(
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                        _load();
                      },
                      icon: const Icon(Icons.clear_rounded),
                      label: const Text('清空搜索'),
                    )
                  : FilledButton.icon(
                      onPressed: () => _openEditor(),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('新建第一条笔记'),
                    ),
            ],
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(28, 4, 28, 8),
          child: Text(
            _query.trim().isEmpty
                ? '共 ${_notes.length} 条笔记，置顶优先'
                : '搜索“${_query.trim()}”命中 ${_notes.length} 条',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 96),
            itemCount: _notes.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final note = _notes[index];
              return _NoteCard(
                note: note,
                onTap: () => _openEditor(note: note),
                onDelete: () => _deleteNote(note),
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _deleteNote(Note note) async {
    final id = note.id;
    if (id == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('删除这条笔记？'),
        content: Text('“${note.title}”删除后不可恢复。'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await widget.db.delete(id);
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('笔记已删除')));
  }
}

class _NoteCard extends StatelessWidget {
  const _NoteCard({
    required this.note,
    required this.onTap,
    required this.onDelete,
  });

  final Note note;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final tags = note.tags
        .split(',')
        .map((tag) => tag.trim())
        .where((tag) => tag.isNotEmpty)
        .toList();
    return Card(
      key: ValueKey<String>('note-${note.id}'),
      margin: EdgeInsets.zero,
      color: note.pinned
          ? colors.primaryContainer.withValues(alpha: 0.45)
          : colors.surfaceContainerLow,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 8, 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        if (note.pinned) ...<Widget>[
                          Icon(
                            Icons.push_pin_rounded,
                            size: 18,
                            color: colors.primary,
                          ),
                          const SizedBox(width: 6),
                        ],
                        Expanded(
                          child: Text(
                            note.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                      ],
                    ),
                    if (note.body.trim().isNotEmpty) ...<Widget>[
                      const SizedBox(height: 6),
                      Text(
                        note.body,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        for (final tag in tags)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: colors.secondaryContainer,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '# $tag',
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(
                                    color: colors.onSecondaryContainer,
                                  ),
                            ),
                          ),
                        Text(
                          _formatTime(note.updatedAt),
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                tooltip: '更多操作',
                onSelected: (value) {
                  if (value == 'delete') onDelete();
                },
                itemBuilder: (_) => const <PopupMenuEntry<String>>[
                  PopupMenuItem<String>(
                    value: 'delete',
                    child: Row(
                      children: <Widget>[
                        Icon(Icons.delete_outline_rounded, size: 20),
                        SizedBox(width: 8),
                        Text('删除'),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _formatTime(DateTime time) {
    String two(int value) => value.toString().padLeft(2, '0');
    return '${time.year}-${two(time.month)}-${two(time.day)} '
        '${two(time.hour)}:${two(time.minute)}';
  }
}
