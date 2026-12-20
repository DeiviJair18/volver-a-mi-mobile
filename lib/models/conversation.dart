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

  String get displayTitle {
    final trimmedTitle = title.trim();
    if (trimmedTitle.isNotEmpty && trimmedTitle != 'Nueva conversación') {
      return trimmedTitle;
    }
    final latest = latestMessage?.content.trim() ?? '';
    if (latest.isNotEmpty) {
      return latest.length <= 48 ? latest : '${latest.substring(0, 45)}...';
    }
    return 'Nueva conversación';
  }

  ConversationModel copyWith({
    String? title,
    MessageModel? latestMessage,
    DateTime? updatedAt,
  }) {
    return ConversationModel(
      id: id,
      title: title ?? this.title,
      latestMessage: latestMessage ?? this.latestMessage,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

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
