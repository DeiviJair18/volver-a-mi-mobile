import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../models/post.dart';
import '../models/post_comment.dart';
import '../services/community_service.dart';

class CommunityProvider extends ChangeNotifier {
  CommunityProvider(this._service);

  final CommunityService _service;

  String _scope = 'all';
  List<PostModel> _posts = [];
  int _currentPage = 1;
  int _lastPage = 1;
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _isPublishing = false;
  String? _errorMessage;

  String get scope => _scope;
  List<PostModel> get posts => List.unmodifiable(_posts);
  bool get hasMore => _currentPage < _lastPage;
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  bool get isPublishing => _isPublishing;
  String? get errorMessage => _errorMessage;

  void reset() {
    _scope = 'all';
    _posts = [];
    _currentPage = 1;
    _lastPage = 1;
    _isLoading = false;
    _isLoadingMore = false;
    _isPublishing = false;
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> setScope(String newScope) async {
    if (_scope == newScope && _posts.isNotEmpty) return;
    _scope = newScope;
    await loadPosts();
  }

  Future<void> loadPosts() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _service.getPosts(scope: _scope, page: 1);
      _posts = result.items;
      _currentPage = result.currentPage;
      _lastPage = result.lastPage;
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'No pudimos cargar las historias de la comunidad.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadMore() async {
    if (!hasMore || _isLoadingMore || _isLoading) return;

    _isLoadingMore = true;
    notifyListeners();

    try {
      final result = await _service.getPosts(
        scope: _scope,
        page: _currentPage + 1,
      );
      _posts = [..._posts, ...result.items];
      _currentPage = result.currentPage;
      _lastPage = result.lastPage;
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } finally {
      _isLoadingMore = false;
      notifyListeners();
    }
  }

  Future<bool> publishPost({
    String? title,
    required String content,
    required bool isAnonymous,
  }) async {
    _isPublishing = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final created = await _service.createPost(
        title: title,
        content: content,
        isAnonymous: isAnonymous,
      );
      _posts = [created, ..._posts];
      _isPublishing = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _isPublishing = false;
      notifyListeners();
      return false;
    } catch (_) {
      _errorMessage = 'No pudimos publicar tu historia.';
      _isPublishing = false;
      notifyListeners();
      return false;
    }
  }

  Future<PostModel?> fetchPostDetail(int postId) async {
    try {
      final detailed = await _service.getPostDetail(postId);
      _replacePost(detailed);
      return detailed;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      return null;
    }
  }

  Future<bool> deletePost(int postId) async {
    try {
      await _service.deletePost(postId);
      _posts = _posts.where((p) => p.id != postId).toList();
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      return false;
    }
  }

  Future<PostCommentModel?> addComment({
    required int postId,
    required String content,
    required bool isAnonymous,
  }) async {
    _errorMessage = null;
    try {
      final comment = await _service.addComment(
        postId: postId,
        content: content,
        isAnonymous: isAnonymous,
      );
      final index = _posts.indexWhere((p) => p.id == postId);
      if (index >= 0) {
        final current = _posts[index];
        _posts[index] = current.copyWith(
          commentsCount: current.commentsCount + 1,
          comments: [...current.comments, comment],
        );
        notifyListeners();
      }
      return comment;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      return null;
    } catch (_) {
      _errorMessage = 'No pudimos publicar tu comentario.';
      notifyListeners();
      return null;
    }
  }

  Future<ReactionToggleResult?> toggleReaction(
    int postId, {
    String type = 'support',
  }) async {
    final index = _posts.indexWhere((p) => p.id == postId);
    PostModel? previous;

    if (index >= 0) {
      previous = _posts[index];
      final hasThisType = previous.myReactions.contains(type);
      final nextReactions = hasThisType
          ? previous.myReactions.where((t) => t != type).toList()
          : [...previous.myReactions, type];
      final delta = hasThisType ? -1 : 1;
      _posts[index] = previous.copyWith(
        reactedByMe: nextReactions.isNotEmpty,
        myReactions: nextReactions,
        reactionsCount: (previous.reactionsCount + delta).clamp(0, 1000000),
      );
      notifyListeners();
    }

    try {
      final result = await _service.toggleReaction(postId: postId, type: type);
      if (index >= 0) {
        final current = _posts[index];
        final updatedMyReactions = result.reacted
            ? {...current.myReactions, result.type}.toList()
            : current.myReactions.where((t) => t != result.type).toList();
        _posts[index] = current.copyWith(
          reactedByMe: updatedMyReactions.isNotEmpty,
          myReactions: updatedMyReactions,
          reactionsCount: result.reactionsCount,
        );
        notifyListeners();
      }
      return result;
    } on ApiException catch (e) {
      if (index >= 0 && previous != null) {
        _posts[index] = previous;
      }
      _errorMessage = e.message;
      notifyListeners();
      return null;
    }
  }

  Future<String?> reportPost({
    required int postId,
    required String reason,
  }) async {
    try {
      await _service.reportPost(postId: postId, reason: reason);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'No pudimos enviar el reporte. Intenta nuevamente.';
    }
  }

  void _replacePost(PostModel updated) {
    final index = _posts.indexWhere((p) => p.id == updated.id);
    if (index >= 0) {
      _posts[index] = updated;
      notifyListeners();
    }
  }
}
