import 'message.dart';

class ConversationModel {
  const ConversationModel({
    required this.id,
    required this.title,
    this.latestMessage,
    this.createdAt,
    this.updatedAt,
  });

  final int id;
  final String title;
  final MessageModel? latestMessage;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory ConversationModel.fromJson(Map<String, dynamic> json) {
    return ConversationModel(
      id: (json['id'] is int)
          ? json['id'] as int
          : int.tryParse('${json['id']}') ?? 0,
      title: (json['title'] ?? 'Nueva conversación').toString(),
      latestMessage: json['latest_message'] is Map<String, dynamic>
          ? MessageModel.fromJson(
              json['latest_message'] as Map<String, dynamic>,
            )
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString())
          : null,
    );
  }
}
