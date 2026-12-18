class PostAuthor {
  const PostAuthor({required this.name, this.avatarUrl});

  final String name;
  final String? avatarUrl;

  String get initial {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'A';
    return trimmed.substring(0, 1).toUpperCase();
  }

  factory PostAuthor.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const PostAuthor(name: 'Anónimo');
    }
    final rawName = (json['name'] ?? 'Anónimo').toString().trim();
    return PostAuthor(
      name: rawName.isEmpty ? 'Anónimo' : rawName,
      avatarUrl: json['avatar_url'] as String?,
    );
  }
}

class PostCommentModel {
  const PostCommentModel({
    required this.id,
    required this.postId,
    required this.content,
    required this.isAnonymous,
    required this.isMine,
    required this.author,
    this.createdAt,
  });

  final int id;
  final int postId;
  final String content;
  final bool isAnonymous;
  final bool isMine;
  final PostAuthor author;
  final DateTime? createdAt;

  factory PostCommentModel.fromJson(Map<String, dynamic> json) {
    return PostCommentModel(
      id: (json['id'] is int)
          ? json['id'] as int
          : int.tryParse('${json['id']}') ?? 0,
      postId: (json['post_id'] is int)
          ? json['post_id'] as int
          : int.tryParse('${json['post_id']}') ?? 0,
      content: (json['content'] ?? '').toString(),
      isAnonymous: json['is_anonymous'] == true,
      isMine: json['is_mine'] == true,
      author: PostAuthor.fromJson(json['author'] as Map<String, dynamic>?),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }
}
