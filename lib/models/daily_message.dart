class DailyMessageModel {
  const DailyMessageModel({
    required this.id,
    required this.message,
    required this.messageDate,
    required this.isFavorite,
    required this.dayNumber,
    this.title,
    this.source = 'ai',
    this.adminQuoteId,
    this.createdAt,
  });

  final int id;
  final String? title;
  final String message;
  final String source;
  final int? adminQuoteId;
  final DateTime? messageDate;
  final bool isFavorite;
  final int dayNumber;
  final DateTime? createdAt;

  bool get isFromAdmin => source == 'admin';

  factory DailyMessageModel.fromJson(Map<String, dynamic> json) {
    final rawTitle = json['title']?.toString().trim();
    final rawSource = json['source']?.toString().trim();
    final rawQuoteId = json['admin_quote_id'];

    return DailyMessageModel(
      id: (json['id'] is int)
          ? json['id'] as int
          : int.tryParse('${json['id']}') ?? 0,
      title: (rawTitle != null && rawTitle.isNotEmpty) ? rawTitle : null,
      message: (json['message'] ?? '').toString(),
      source: (rawSource != null && rawSource.isNotEmpty) ? rawSource : 'ai',
      adminQuoteId: rawQuoteId == null
          ? null
          : (rawQuoteId is int ? rawQuoteId : int.tryParse('$rawQuoteId')),
      messageDate: json['message_date'] != null
          ? DateTime.tryParse(json['message_date'].toString())
          : null,
      isFavorite: json['is_favorite'] == true,
      dayNumber: (json['day_number'] is int)
          ? json['day_number'] as int
          : int.tryParse('${json['day_number']}') ?? 1,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }

  DailyMessageModel copyWith({
    bool? isFavorite,
    String? title,
    String? source,
    int? adminQuoteId,
  }) {
    return DailyMessageModel(
      id: id,
      title: title ?? this.title,
      message: message,
      source: source ?? this.source,
      adminQuoteId: adminQuoteId ?? this.adminQuoteId,
      messageDate: messageDate,
      isFavorite: isFavorite ?? this.isFavorite,
      dayNumber: dayNumber,
      createdAt: createdAt,
    );
  }
}
