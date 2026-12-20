import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../models/conversation.dart';
import '../models/message.dart';
import '../services/chat_service.dart';

class ChatProvider extends ChangeNotifier {
  ChatProvider(
    this._service, {
    List<ConversationModel> initialConversations = const [],
    ConversationModel? initialActiveConversation,
    List<MessageModel> initialMessages = const [],
    int? initialAnimatingMessageId,
  }) : _conversations = List<ConversationModel>.from(initialConversations),
       _activeConversation = initialActiveConversation,
       _messages = List<MessageModel>.from(initialMessages),
       _animatingMessageId = initialAnimatingMessageId;

  final ChatService _service;

  List<ConversationModel> _conversations;
  ConversationModel? _activeConversation;
  List<MessageModel> _messages;
  int? _animatingMessageId;
  bool _isLoading = false;
  bool _isLoadingHistory = false;
  bool _isSending = false;
  String? _errorMessage;

  List<ConversationModel> get conversations =>
      List.unmodifiable(_conversations);
  ConversationModel? get activeConversation => _activeConversation;
  List<MessageModel> get messages => List.unmodifiable(_messages);
  int? get animatingMessageId => _animatingMessageId;
  bool get isLoading => _isLoading;
  bool get isLoadingHistory => _isLoadingHistory;
  bool get isSending => _isSending;
  String? get errorMessage => _errorMessage;

  void markAnimationComplete(int messageId) {
    if (_animatingMessageId == messageId) {
      _animatingMessageId = null;
      notifyListeners();
    }
  }

  void reset() {
    _conversations = [];
    _activeConversation = null;
    _messages = [];
    _animatingMessageId = null;
    _isLoading = false;
    _isLoadingHistory = false;
    _isSending = false;
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> initializeChat({bool force = false}) async {
    if (_activeConversation != null && !force) return;

    _isLoading = true;
    _errorMessage = null;
    _animatingMessageId = null;
    notifyListeners();

    try {
      _conversations = await _service.getConversations();
      if (_conversations.isEmpty) {
        final created = await _service.createConversation(
          title: 'Acompañamiento diario',
        );
        _conversations = [created];
        _activeConversation = created;
        _messages = [];
      } else {
        await selectConversation(_conversations.first.id, notifyLoading: false);
      }
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'No pudimos cargar tu espacio de acompañamiento.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refreshConversations() async {
    _isLoadingHistory = true;
    notifyListeners();

    try {
      final fetched = await _service.getConversations();
      _conversations = fetched;
      if (_activeConversation != null) {
        final match = fetched.where((c) => c.id == _activeConversation!.id);
        if (match.isNotEmpty) {
          _activeConversation = match.first;
        }
      }
    } catch (_) {
      // Keep current cached conversation list if refresh fails.
    } finally {
      _isLoadingHistory = false;
      notifyListeners();
    }
  }

  Future<void> selectConversation(
    int conversationId, {
    bool notifyLoading = true,
  }) async {
    _animatingMessageId = null;

    if (notifyLoading) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      final result = await _service.getMessages(conversationId);
      _activeConversation = result.conversation;
      _messages = result.messages;
      _upsertConversation(result.conversation, moveToTop: false);
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'No pudimos cargar los mensajes de esta conversación.';
    } finally {
      if (notifyLoading) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<void> startNewConversation() async {
    _isLoading = true;
    _errorMessage = null;
    _animatingMessageId = null;
    notifyListeners();

    try {
      final created = await _service.createConversation(
        title: 'Nueva conversación',
      );
      _upsertConversation(created, moveToTop: true);
      _activeConversation = created;
      _messages = [];
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'No pudimos crear una nueva conversación.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> sendMessage(String content) async {
    final trimmed = content.trim();
    if (trimmed.isEmpty || _isSending) return false;

    _isSending = true;
    _errorMessage = null;

    // Ensure there is an active conversation.
    if (_activeConversation == null) {
      try {
        final created = await _service.createConversation(
          title: 'Acompañamiento diario',
        );
        _upsertConversation(created, moveToTop: true);
        _activeConversation = created;
      } on ApiException catch (e) {
        _errorMessage = e.message;
        _isSending = false;
        notifyListeners();
        return false;
      }
    }

    final wasFirstMessage = _messages.isEmpty;
    final conversationId = _activeConversation!.id;
    final optimisticMessage = MessageModel(
      id: -DateTime.now().millisecondsSinceEpoch,
      conversationId: conversationId,
      role: 'user',
      content: trimmed,
      createdAt: DateTime.now(),
    );

    _messages = [..._messages, optimisticMessage];
    notifyListeners();

    try {
      final result = await _service.sendMessage(
        conversationId: conversationId,
        content: trimmed,
      );
      _messages = [
        ..._messages.where((m) => m.id != optimisticMessage.id),
        result.userMessage,
        result.assistantMessage,
      ];
      _animatingMessageId = result.assistantMessage.id;

      // Update active conversation metadata & friendly excerpt title in history.
      final currentTitle = _activeConversation!.title.trim();
      final resolvedTitle =
          (wasFirstMessage &&
              (currentTitle.isEmpty || currentTitle == 'Nueva conversación'))
          ? (trimmed.length <= 48 ? trimmed : '${trimmed.substring(0, 45)}...')
          : _activeConversation!.title;

      final updatedConv = _activeConversation!.copyWith(
        title: resolvedTitle,
        latestMessage: result.assistantMessage,
        updatedAt: result.assistantMessage.createdAt ?? DateTime.now(),
      );
      _activeConversation = updatedConv;
      _upsertConversation(updatedConv, moveToTop: true);

      _isSending = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _messages = _messages.where((m) => m.id != optimisticMessage.id).toList();
      _errorMessage = e.message;
      _isSending = false;
      notifyListeners();
      return false;
    } catch (_) {
      _messages = _messages.where((m) => m.id != optimisticMessage.id).toList();
      _errorMessage = 'No pudimos enviar tu mensaje. Intenta nuevamente.';
      _isSending = false;
      notifyListeners();
      return false;
    }
  }

  void _upsertConversation(
    ConversationModel conversation, {
    required bool moveToTop,
  }) {
    final existingIndex = _conversations.indexWhere(
      (c) => c.id == conversation.id,
    );
    final updated = List<ConversationModel>.from(_conversations);
    if (existingIndex >= 0) {
      if (moveToTop) {
        updated.removeAt(existingIndex);
        updated.insert(0, conversation);
      } else {
        updated[existingIndex] = conversation;
      }
    } else {
      updated.insert(0, conversation);
    }
    _conversations = updated;
  }
}
