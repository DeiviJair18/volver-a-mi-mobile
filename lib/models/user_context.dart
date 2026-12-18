class UserContextModel {
  const UserContextModel({
    required this.id,
    this.rawStory,
    this.situation,
    this.mainDifficulty,
    this.recurringThoughts,
    this.triggers,
    this.emotionalNeed,
    this.goal,
    this.aiSummary,
    this.createdAt,
    this.updatedAt,
  });

  final int id;
  final String? rawStory;
  final String? situation;
  final String? mainDifficulty;
  final String? recurringThoughts;
  final String? triggers;
  final String? emotionalNeed;
  final String? goal;
  final String? aiSummary;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory UserContextModel.fromJson(Map<String, dynamic> json) {
    return UserContextModel(
      id: (json['id'] is int)
          ? json['id'] as int
          : int.tryParse('${json['id']}') ?? 0,
      rawStory: json['raw_story'] as String?,
      situation: json['situation'] as String?,
      mainDifficulty: json['main_difficulty'] as String?,
      recurringThoughts: json['recurring_thoughts'] as String?,
      triggers: json['triggers'] as String?,
      emotionalNeed: json['emotional_need'] as String?,
      goal: json['goal'] as String?,
      aiSummary: json['ai_summary'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toUpdatePayload() {
    return {
      'situation': situation,
      'main_difficulty': mainDifficulty,
      'recurring_thoughts': recurringThoughts,
      'triggers': triggers,
      'emotional_need': emotionalNeed,
      'goal': goal,
      'ai_summary': aiSummary,
    };
  }
}
