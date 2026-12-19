class InspirationItemModel {
  const InspirationItemModel({
    required this.id,
    required this.type,
    required this.title,
    this.summary,
    this.content,
    this.url,
    this.thumbnailUrl,
    this.category,
    this.isFeatured = false,
    this.isPublished = true,
    this.sortOrder = 0,
    this.authorName,
    this.createdAt,
  });

  final int id;
  final String type; // 'story' | 'video' | 'channel'
  final String title;
  final String? summary;
  final String? content;
  final String? url;
  final String? thumbnailUrl;
  final String? category;
  final bool isFeatured;
  final bool isPublished;
  final int sortOrder;
  final String? authorName;
  final DateTime? createdAt;

  bool get isStory => type == 'story';
  bool get isVideo => type == 'video';
  bool get isChannel => type == 'channel';

  String get typeLabel => switch (type) {
    'story' => 'Relato',
    'video' => 'Video',
    'channel' => 'Canal',
    _ => 'Recurso',
  };

  factory InspirationItemModel.fromJson(Map<String, dynamic> json) {
    String? parsedAuthor;
    final author = json['author'];
    if (author is Map<String, dynamic> && author['name'] != null) {
      parsedAuthor = author['name'].toString();
    }

    return InspirationItemModel(
      id: (json['id'] is int)
          ? json['id'] as int
          : int.tryParse('${json['id']}') ?? 0,
      type: (json['type'] ?? 'story').toString(),
      title: (json['title'] ?? '').toString(),
      summary: json['summary'] as String?,
      content: json['content'] as String?,
      url: json['url'] as String?,
      thumbnailUrl: json['thumbnail_url'] as String?,
      category: json['category'] as String?,
      isFeatured: json['is_featured'] == true,
      isPublished: json['is_published'] != false,
      sortOrder: (json['sort_order'] is int)
          ? json['sort_order'] as int
          : int.tryParse('${json['sort_order']}') ?? 0,
      authorName: parsedAuthor,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }
}
