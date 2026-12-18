import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../models/conversation.dart';
import '../models/message.dart';
import '../services/chat_service.dart';

class ChatProvider extends ChangeNotifier {
  ChatProvider(this._service);

  final ChatService _service;

  List<ConversationModel> _conversations = [];
  ConversationModel? _activeConversation;
  List<MessageModel> _messages = [];
  bool _isLoading = false;
  bool _isSending = false;
  String? _errorMessage;

  List<ConversationModel> get conversations =>
      List.unmodifiable(_conversations);
  ConversationModel? get activeConversation => _activeConversation;
  List<MessageModel> get messages => List.unmodifiable(_messages);
  bool get isLoading => _isLoading;
  bool get isSending => _isSending;
  String? get errorMessage => _errorMessage;

  void reset() {
    _conversations = [];
    _activeConversation = null;
    _messages = [];
    _isLoading = false;
    _isSending = false;
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> initializeChat({bool force = false}) async {
    if (_activeConversation != null && !force) return;

    _isLoading = true;
    _errorMessage = null;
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

  Future<void> selectConversation(
    int conversationId, {
    bool notifyLoading = true,
  }) async {
    if (notifyLoading) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      final result = await _service.getMessages(conversationId);
      _activeConversation = result.conversation;
      _messages = result.messages;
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
    notifyListeners();

    try {
      final created = await _service.createConversation(
        title: 'Nueva conversación',
      );
      _conversations = [created, ..._conversations];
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
        _conversations = [created, ..._conversations];
        _activeConversation = created;
      } on ApiException catch (e) {
        _errorMessage = e.message;
        _isSending = false;
        notifyListeners();
        return false;
      }
    }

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
}
