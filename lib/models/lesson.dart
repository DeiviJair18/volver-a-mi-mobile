class LessonModel {
  const LessonModel({
    required this.id,
    required this.content,
    this.title,
    this.publishDate,
    this.authorName,
    this.createdAt,
  });

  final int id;
  final String? title;
  final String content;
  final DateTime? publishDate;
  final String? authorName;
  final DateTime? createdAt;

  String get displayTitle =>
      (title != null && title!.trim().isNotEmpty)
          ? title!.trim()
          : 'Lección del creador';

  factory LessonModel.fromJson(Map<String, dynamic> json) {
    final rawTitle = json['title']?.toString().trim();
    final author = json['author'];
    final authorName = author is Map<String, dynamic>
        ? author['name']?.toString().trim()
        : null;

    return LessonModel(
      id: (json['id'] is int)
          ? json['id'] as int
          : int.tryParse('${json['id']}') ?? 0,
      title: (rawTitle != null && rawTitle.isNotEmpty) ? rawTitle : null,
      content: (json['content'] ?? '').toString(),
      publishDate: json['publish_date'] != null
          ? DateTime.tryParse(json['publish_date'].toString())
          : null,
      authorName: (authorName != null && authorName.isNotEmpty)
          ? authorName
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }
}
