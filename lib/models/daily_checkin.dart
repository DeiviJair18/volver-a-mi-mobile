class DailyCheckinModel {
  const DailyCheckinModel({
    required this.id,
    required this.mood,
    this.note,
    this.checkinDate,
    this.createdAt,
    this.updatedAt,
  });

  final int id;
  final String mood;
  final String? note;
  final DateTime? checkinDate;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory DailyCheckinModel.fromJson(Map<String, dynamic> json) {
    return DailyCheckinModel(
      id: (json['id'] is int)
          ? json['id'] as int
          : int.tryParse('${json['id']}') ?? 0,
      mood: (json['mood'] ?? 'en_calma').toString(),
      note: json['note'] as String?,
      checkinDate: json['checkin_date'] != null
          ? DateTime.tryParse(json['checkin_date'].toString())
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
