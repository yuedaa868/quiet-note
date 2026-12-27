import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/note.dart';

/// 文件通道：把全部笔记一次性写成 JSON 快照。
class NotesExporter {
  const NotesExporter._();

  static String encode(List<Note> notes) {
    return const JsonEncoder.withIndent('  ').convert(<String, Object?>{
      'app': 'quiet_note',
      'source': '教学示例数据',
      'exportedAt': DateTime.now().toIso8601String(),
      'count': notes.length,
      'notes': notes.map((note) => note.toJson()).toList(),
    });
  }

  static Future<File> export(List<Note> notes) async {
    final content = encode(notes);
    // 首选课程要求的“应用文档目录”；在只读的“文档”目录等环境中，
    // 自动降级到应用私有支持目录，保证导出功能可用。
    try {
      return await _writeTo(await getApplicationDocumentsDirectory(), content);
    } on FileSystemException {
      try {
        return await _writeTo(await getApplicationSupportDirectory(), content);
      } on FileSystemException {
        // 某些受限环境只允许写工作目录；保留最后一条兜底路径，
        // 导出的文件内容与格式完全一致。
        return _writeTo(Directory.current, content);
      }
    }
  }

  static Future<File> _writeTo(Directory dir, String content) async {
    if (!await dir.exists()) await dir.create(recursive: true);
    final file = File(p.join(dir.path, 'quiet_note_export.json'));
    await file.writeAsString(content, flush: true);
    return file;
  }
}
