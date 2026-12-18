import '../core/api_client.dart';
import '../models/post.dart';
import '../models/post_comment.dart';

class ReactionToggleResult {
  const ReactionToggleResult({
    required this.reacted,
    required this.type,
    required this.reactionsCount,
  });

  final bool reacted;
  final String type;
  final int reactionsCount;
}

class CommunityService {
  CommunityService(this._apiClient);

  final ApiClient _apiClient;

  Future<PaginatedPosts> getPosts({
    String scope = 'all',
    int page = 1,
    int perPage = 15,
  }) async {
    final response = await _apiClient.get(
      '/posts',
      queryParameters: {'scope': scope, 'page': page, 'per_page': perPage},
    );
    final data = response.data as Map<String, dynamic>;
    final rawItems = data['data'];
    final items = rawItems is List
        ? rawItems
              .whereType<Map<String, dynamic>>()
              .map(PostModel.fromJson)
              .toList()
        : <PostModel>[];

    final meta = data['meta'] as Map<String, dynamic>?;
    final currentPage = (meta?['current_page'] is int)
        ? meta!['current_page'] as int
        : page;
    final lastPage = (meta?['last_page'] is int)
        ? meta!['last_page'] as int
        : page;

    return PaginatedPosts(
      items: items,
      currentPage: currentPage,
      lastPage: lastPage,
    );
  }

  Future<PostModel> createPost({
    String? title,
    required String content,
    required bool isAnonymous,
  }) async {
    final response = await _apiClient.post(
      '/posts',
      data: {
        if (title != null && title.trim().isNotEmpty) 'title': title.trim(),
        'content': content.trim(),
        'is_anonymous': isAnonymous,
      },
    );
    return PostModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<PostModel> getPostDetail(int postId) async {
    final response = await _apiClient.get('/posts/$postId');
    return PostModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> deletePost(int postId) async {
    await _apiClient.delete('/posts/$postId');
  }

  Future<PostCommentModel> addComment({
    required int postId,
    required String content,
    required bool isAnonymous,
  }) async {
    final response = await _apiClient.post(
      '/posts/$postId/comments',
      data: {'content': content.trim(), 'is_anonymous': isAnonymous},
    );
    return PostCommentModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<ReactionToggleResult> toggleReaction({
    required int postId,
    String type = 'support',
  }) async {
    final response = await _apiClient.post(
      '/posts/$postId/reactions',
      data: {'type': type},
    );
    final data = response.data as Map<String, dynamic>;
    return ReactionToggleResult(
      reacted: data['reacted'] == true,
      type: (data['type'] ?? type).toString(),
      reactionsCount: (data['reactions_count'] is int)
          ? data['reactions_count'] as int
          : int.tryParse('${data['reactions_count']}') ?? 0,
    );
  }

  Future<void> reportPost({required int postId, required String reason}) async {
    await _apiClient.post(
      '/posts/$postId/report',
      data: {'reason': reason.trim()},
    );
  }
}
