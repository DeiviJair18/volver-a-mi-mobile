import '../core/api_client.dart';
import '../models/conversation.dart';
import '../models/message.dart';

class ConversationMessagesResult {
  const ConversationMessagesResult({
    required this.conversation,
    required this.messages,
  });

  final ConversationModel conversation;
  final List<MessageModel> messages;
}

class SendMessageResult {
  const SendMessageResult({
    required this.userMessage,
    required this.assistantMessage,
  });

  final MessageModel userMessage;
  final MessageModel assistantMessage;
}

class ChatService {
  ChatService(this._apiClient);

  final ApiClient _apiClient;

  Future<List<ConversationModel>> getConversations() async {
    final response = await _apiClient.get('/conversations');
    final data = response.data as Map<String, dynamic>;
    final rawList = data['data'];
    if (rawList is! List) return const [];
    return rawList
        .whereType<Map<String, dynamic>>()
        .map(ConversationModel.fromJson)
        .toList();
  }

  Future<ConversationModel> createConversation({String? title}) async {
    final response = await _apiClient.post(
      '/conversations',
      data: {if (title != null && title.trim().isNotEmpty) 'title': title},
    );
    return ConversationModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<ConversationMessagesResult> getMessages(int conversationId) async {
    final response = await _apiClient.get(
      '/conversations/$conversationId/messages',
    );
    final data = response.data as Map<String, dynamic>;
    final conversation = ConversationModel.fromJson(
      data['conversation'] as Map<String, dynamic>,
    );
    final rawMessages = data['messages'];
    final messages = rawMessages is List
        ? rawMessages
              .whereType<Map<String, dynamic>>()
              .map(MessageModel.fromJson)
              .toList()
        : <MessageModel>[];

    return ConversationMessagesResult(
      conversation: conversation,
      messages: messages,
    );
  }

  Future<SendMessageResult> sendMessage({
    required int conversationId,
    required String content,
  }) async {
    final response = await _apiClient.post(
      '/conversations/$conversationId/messages',
      data: {'content': content.trim()},
    );
    final data = response.data as Map<String, dynamic>;
    return SendMessageResult(
      userMessage: MessageModel.fromJson(
        data['user_message'] as Map<String, dynamic>,
      ),
      assistantMessage: MessageModel.fromJson(
        data['assistant_message'] as Map<String, dynamic>,
      ),
    );
  }
}
