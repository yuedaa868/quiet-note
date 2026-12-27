import 'dart:io';

import 'package:path/path.dart' as p;
// Android/iOS 端继续走 sqflite 原生实现；桌面端在 _db() 中切换 ffi。
// ignore: unnecessary_import
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../models/note.dart';

/// 静记的 SQLite 数据层。
///
/// 建表、增删改查、置顶排序和参数化模糊搜索都在这里完成；界面层只调用本类。
class NotesDb {
  NotesDb({this.path, this.useNoIsolate = false});

  final String? path;

  /// 测试时使用同 isolate 的 ffi 工厂，避免 widget test 等待后台 isolate。
  final bool useNoIsolate;

  Database? _database;

  Future<Database> _db() async {
    final cached = _database;
    if (cached != null && cached.isOpen) return cached;

    // sqflite 原生支持 Android/iOS；Windows/Linux 使用官方 ffi 适配层。
    if (!Platform.isAndroid && !Platform.isIOS) {
      sqfliteFfiInit();
      databaseFactory = useNoIsolate
          ? databaseFactoryFfiNoIsolate
          : databaseFactoryFfi;
    }
    final dbPath = path ?? p.join(await getDatabasesPath(), 'quiet_note.db');
    _database = await openDatabase(
      dbPath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE notes(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            body TEXT NOT NULL DEFAULT '',
            tags TEXT NOT NULL DEFAULT '',
            pinned INTEGER NOT NULL DEFAULT 0,
            updatedAt TEXT NOT NULL
          )
        ''');
        await db.execute(
          'CREATE INDEX idx_notes_sort ON notes(pinned DESC, updatedAt DESC)',
        );
      },
    );
    return _database!;
  }

  Future<int> add(Note note) async {
    final db = await _db();
    return db.insert('notes', note.toMap()..remove('id'));
  }

  Future<int> update(Note note) async {
    final db = await _db();
    return db.update(
      'notes',
      note.toMap()..remove('id'),
      where: 'id = ?',
      whereArgs: <Object?>[note.id],
    );
  }

  Future<int> delete(int id) async {
    final db = await _db();
    return db.delete('notes', where: 'id = ?', whereArgs: <Object?>[id]);
  }

  Future<int> count() async {
    final db = await _db();
    final rows = await db.rawQuery('SELECT COUNT(*) AS c FROM notes');
    return (rows.first['c'] as num?)?.toInt() ?? 0;
  }

  /// 空查询返回全部，非空走 LIKE 参数化查询；置顶优先，然后按更新时间倒序。
  Future<List<Note>> query({String keyword = ''}) async {
    final db = await _db();
    final kw = keyword.trim();
    final rows = kw.isEmpty
        ? await db.query('notes', orderBy: 'pinned DESC, updatedAt DESC')
        : await db.query(
            'notes',
            where: 'title LIKE ? OR body LIKE ? OR tags LIKE ?',
            whereArgs: <Object?>['%$kw%', '%$kw%', '%$kw%'],
            orderBy: 'pinned DESC, updatedAt DESC',
          );
    return rows.map(Note.fromMap).toList(growable: false);
  }

  /// 首次运行且表为空时写入三条明确标注“示例数据”的笔记，便于验收三态。
  Future<void> seedDemoIfEmpty() async {
    if (await count() > 0) return;
    final now = DateTime.now();
    await add(
      Note(
        title: '第三阶段验收清单（示例数据）',
        body: '【示例数据】检查主题重启保持、增删改查、参数化搜索和 JSON 导出。',
        tags: '课程,验收',
        pinned: true,
        updatedAt: now,
      ),
    );
    await add(
      Note(
        title: '静记界面备忘（示例数据）',
        body: '【示例数据】首页使用搜索栏、笔记卡片和 FAB；设置页切换主题并导出。',
        tags: '设计,课程',
        pinned: false,
        updatedAt: now.subtract(const Duration(hours: 2)),
      ),
    );
    await add(
      Note(
        title: '周末采购（示例数据）',
        body: '【示例数据】牛奶、燕麦、水果；用于演示普通笔记的删除与搜索。',
        tags: '生活',
        pinned: false,
        updatedAt: now.subtract(const Duration(days: 1)),
      ),
    );
  }

  Future<void> close() async {
    final db = _database;
    _database = null;
    if (db != null && db.isOpen) await db.close();
  }
}
