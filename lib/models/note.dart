/// 静记的笔记模型。字段与 SQLite notes 表一一对应。
class Note {
  const Note({
    this.id,
    required this.title,
    required this.body,
    required this.tags,
    required this.pinned,
    required this.updatedAt,
  });

  final int? id;
  final String title;
  final String body;
  final String tags;
  final bool pinned;
  final DateTime updatedAt;

  Note copyWith({
    int? id,
    String? title,
    String? body,
    String? tags,
    bool? pinned,
    DateTime? updatedAt,
  }) {
    return Note(
      id: id ?? this.id,
      title: title ?? this.title,
      body: body ?? this.body,
      tags: tags ?? this.tags,
      pinned: pinned ?? this.pinned,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() => <String, Object?>{
    if (id != null) 'id': id,
    'title': title,
    'body': body,
    'tags': tags,
    'pinned': pinned ? 1 : 0,
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory Note.fromMap(Map<String, Object?> map) {
    return Note(
      id: (map['id'] as num?)?.toInt(),
      title: map['title'] as String? ?? '',
      body: map['body'] as String? ?? '',
      tags: map['tags'] as String? ?? '',
      pinned: ((map['pinned'] as num?)?.toInt() ?? 0) == 1,
      updatedAt:
          DateTime.tryParse(map['updatedAt'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'title': title,
    'body': body,
    'tags': tags
        .split(',')
        .map((tag) => tag.trim())
        .where((tag) => tag.isNotEmpty)
        .toList(),
    'pinned': pinned,
    'updatedAt': updatedAt.toIso8601String(),
  };
}
