import 'post_comment.dart';

class PostModel {
  const PostModel({
    required this.id,
    this.title,
    required this.content,
    required this.isAnonymous,
    required this.status,
    required this.isMine,
    required this.author,
    required this.reactionsCount,
    required this.commentsCount,
    required this.reactedByMe,
    this.myReactions = const [],
    this.comments = const [],
    this.createdAt,
    this.updatedAt,
  });

  final int id;
  final String? title;
  final String content;
  final bool isAnonymous;
  final String status;
  final bool isMine;
  final PostAuthor author;
  final int reactionsCount;
  final int commentsCount;
  final bool reactedByMe;
  final List<String> myReactions;
  final List<PostCommentModel> comments;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory PostModel.fromJson(Map<String, dynamic> json) {
    final rawComments = json['comments'];
    final parsedComments = <PostCommentModel>[];
    if (rawComments is List) {
      for (final item in rawComments) {
        if (item is Map<String, dynamic>) {
          parsedComments.add(PostCommentModel.fromJson(item));
        }
      }
    }

    final rawMyReactions = json['my_reactions'];
    final parsedMyReactions = <String>[];
    if (rawMyReactions is List) {
      for (final item in rawMyReactions) {
        parsedMyReactions.add(item.toString());
      }
    }

    return PostModel(
      id: (json['id'] is int)
          ? json['id'] as int
          : int.tryParse('${json['id']}') ?? 0,
      title: json['title'] as String?,
      content: (json['content'] ?? '').toString(),
      isAnonymous: json['is_anonymous'] == true,
      status: (json['status'] ?? 'active').toString(),
      isMine: json['is_mine'] == true,
      author: PostAuthor.fromJson(json['author'] as Map<String, dynamic>?),
      reactionsCount: (json['reactions_count'] is int)
          ? json['reactions_count'] as int
          : int.tryParse('${json['reactions_count']}') ?? 0,
      commentsCount: (json['comments_count'] is int)
          ? json['comments_count'] as int
          : int.tryParse('${json['comments_count']}') ?? 0,
      reactedByMe: json['reacted_by_me'] == true,
      myReactions: parsedMyReactions,
      comments: parsedComments,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString())
          : null,
    );
  }

  PostModel copyWith({
    int? reactionsCount,
    int? commentsCount,
    bool? reactedByMe,
    List<String>? myReactions,
    List<PostCommentModel>? comments,
  }) {
    return PostModel(
      id: id,
      title: title,
      content: content,
      isAnonymous: isAnonymous,
      status: status,
      isMine: isMine,
      author: author,
      reactionsCount: reactionsCount ?? this.reactionsCount,
      commentsCount: commentsCount ?? this.commentsCount,
      reactedByMe: reactedByMe ?? this.reactedByMe,
      myReactions: myReactions ?? this.myReactions,
      comments: comments ?? this.comments,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}

class PaginatedPosts {
  const PaginatedPosts({
    required this.items,
    required this.currentPage,
    required this.lastPage,
  });

  final List<PostModel> items;
  final int currentPage;
  final int lastPage;

  bool get hasMore => currentPage < lastPage;
}
