class DailyMessageModel {
  const DailyMessageModel({
    required this.id,
    required this.message,
    required this.messageDate,
    required this.isFavorite,
    required this.dayNumber,
    this.createdAt,
  });

  final int id;
  final String message;
  final DateTime? messageDate;
  final bool isFavorite;
  final int dayNumber;
  final DateTime? createdAt;

  factory DailyMessageModel.fromJson(Map<String, dynamic> json) {
    return DailyMessageModel(
      id: (json['id'] is int)
          ? json['id'] as int
          : int.tryParse('${json['id']}') ?? 0,
      message: (json['message'] ?? '').toString(),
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

  DailyMessageModel copyWith({bool? isFavorite}) {
    return DailyMessageModel(
      id: id,
      message: message,
      messageDate: messageDate,
      isFavorite: isFavorite ?? this.isFavorite,
      dayNumber: dayNumber,
      createdAt: createdAt,
    );
  }
}
