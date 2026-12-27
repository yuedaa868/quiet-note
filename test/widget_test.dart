import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiet_note/main.dart';
import 'package:quiet_note/models/note.dart';
import 'package:quiet_note/pages/home_page.dart';
import 'package:quiet_note/pages/note_editor_page.dart';
import 'package:quiet_note/pages/settings_page.dart';
import 'package:quiet_note/services/notes_db.dart';
import 'package:quiet_note/services/notes_exporter.dart';
import 'package:quiet_note/services/theme_store.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('主题：首次加载回退 system，保存后可重新读取', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    const store = ThemeStore();
    expect(await store.load(), ThemeMode.system);

    await store.save(ThemeMode.dark);
    expect(await store.load(), ThemeMode.dark);

    SharedPreferences.setMockInitialValues(<String, Object>{
      ThemeStore.key: 'not-a-mode',
    });
    expect(await store.load(), ThemeMode.system);
  });

  test('SQLite：增删改查、置顶排序、参数化模糊搜索', () async {
    final db = NotesDb(path: inMemoryDatabasePath, useNoIsolate: true);
    await db.seedDemoIfEmpty();
    expect(await db.count(), 3);

    final all = await db.query();
    expect(all.first.pinned, isTrue);
    expect(all.first.title, contains('第三阶段验收清单'));

    final id = await db.add(
      Note(
        title: 'SQL 注入测试',
        body: "' OR '1'='1 只应作为普通文字",
        tags: '安全',
        pinned: false,
        updatedAt: DateTime(2026, 12, 26, 12),
      ),
    );
    expect(await db.count(), 4);

    final hits = await db.query(keyword: "OR '1'='1");
    expect(hits, hasLength(1));
    expect(hits.first.id, id);

    final updated = (await db.query(keyword: 'SQL 注入测试')).first.copyWith(
      title: 'SQL 注入测试（已置顶）',
      pinned: true,
      updatedAt: DateTime.now(),
    );
    await db.update(updated);
    final afterUpdate = await db.query();
    expect(afterUpdate.first.title, 'SQL 注入测试（已置顶）');
    expect(afterUpdate.first.pinned, isTrue);

    await db.delete(id);
    expect(await db.count(), 3);
    await db.close();
  });

  test('导出 JSON：包含条数、来源与全部字段', () async {
    final notes = <Note>[
      Note(
        id: 1,
        title: '标题',
        body: '正文',
        tags: '课程,验收',
        pinned: true,
        updatedAt: DateTime(2026, 12, 26, 12),
      ),
    ];
    final json = NotesExporter.encode(notes);
    expect(json, contains('"count": 1'));
    expect(json, contains('"source": "教学示例数据"'));
    expect(json, contains('"tags": ['));
    expect(json, contains('"课程"'));
  });

  testWidgets('标题必填校验：空表单直接保存会被拦截', (tester) async {
    final db = NotesDb(path: inMemoryDatabasePath, useNoIsolate: true);
    await tester.pumpWidget(
      MaterialApp(home: NoteEditorPage(db: db, autoValidate: true)),
    );
    await tester.pumpAndSettle();
    expect(find.text('标题不能为空'), findsOneWidget);
    await db.close();
  });

  testWidgets('新建流程：FAB→填写→保存→列表出现，搜索可命中', (tester) async {
    tester.view.physicalSize = const Size(1300, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final db = NotesDb(path: inMemoryDatabasePath, useNoIsolate: true);
    await db.seedDemoIfEmpty();
    await tester.pumpWidget(
      MaterialApp(
        home: HomePage(
          db: db,
          themeMode: ThemeMode.light,
          onThemeChanged: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('第三阶段验收清单'), findsOneWidget);

    await tester.tap(find.byKey(const Key('addNoteFab')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('noteTitleField')), '新增验收笔记');
    await tester.enterText(
      find.byKey(const Key('noteBodyField')),
      '用于验证新建与搜索流程',
    );
    await tester.enterText(find.byKey(const Key('noteTagsField')), '验收');
    await tester.tap(find.byKey(const Key('saveNoteButton')));
    await tester.pumpAndSettle();
    expect(find.text('新增验收笔记'), findsOneWidget);

    final searchField = find.descendant(
      of: find.byType(SearchBar),
      matching: find.byType(TextField),
    );
    await tester.enterText(searchField, '不存在的关键词');
    await tester.pumpAndSettle();
    expect(find.text('没有找到相关笔记'), findsOneWidget);

    await tester.enterText(searchField, '验收');
    await tester.pumpAndSettle();
    expect(find.text('新增验收笔记'), findsOneWidget);
    await db.close();
  });

  testWidgets('设置页：切换深色后重新创建 App 仍能读回', (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final db = NotesDb(path: inMemoryDatabasePath, useNoIsolate: true);
    await db.seedDemoIfEmpty();
    await tester.pumpWidget(QuietNoteApp(db: db));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();

    await tester.tap(find.text('深色'));
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.byType(SettingsPage))).brightness,
      Brightness.dark,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await tester.pumpWidget(QuietNoteApp(db: db));
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.byType(HomePage))).brightness,
      Brightness.dark,
    );
    await db.close();
  });
}
