class UserContextModel {
  const UserContextModel({
    required this.id,
    this.versionNumber = 1,
    this.isCurrent = true,
    this.rawStory,
    this.situation,
    this.mainDifficulty,
    this.recurringThoughts,
    this.triggers,
    this.emotionalNeed,
    this.goal,
    this.aiSummary,
    this.archivedAt,
    this.createdAt,
    this.updatedAt,
  });

  final int id;
  final int versionNumber;
  final bool isCurrent;
  final String? rawStory;
  final String? situation;
  final String? mainDifficulty;
  final String? recurringThoughts;
  final String? triggers;
  final String? emotionalNeed;
  final String? goal;
  final String? aiSummary;
  final DateTime? archivedAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory UserContextModel.fromJson(Map<String, dynamic> json) {
    return UserContextModel(
      id: (json['id'] is int)
          ? json['id'] as int
          : int.tryParse('${json['id']}') ?? 0,
      versionNumber: (json['version_number'] is int)
          ? json['version_number'] as int
          : int.tryParse('${json['version_number']}') ?? 1,
      isCurrent: json['is_current'] == null ? true : json['is_current'] == true,
      rawStory: json['raw_story'] as String?,
      situation: json['situation'] as String?,
      mainDifficulty: json['main_difficulty'] as String?,
      recurringThoughts: json['recurring_thoughts'] as String?,
      triggers: json['triggers'] as String?,
      emotionalNeed: json['emotional_need'] as String?,
      goal: json['goal'] as String?,
      aiSummary: json['ai_summary'] as String?,
      archivedAt: json['archived_at'] != null
          ? DateTime.tryParse(json['archived_at'].toString())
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

class UserContextHistoryBundle {
  const UserContextHistoryBundle({
    required this.current,
    this.history = const [],
    this.canUpdateRecommended = true,
    this.daysUntilNextUpdate = 0,
  });

  final UserContextModel? current;
  final List<UserContextModel> history;
  final bool canUpdateRecommended;
  final int daysUntilNextUpdate;

  factory UserContextHistoryBundle.fromJson(Map<String, dynamic> json) {
    if (json.containsKey('current')) {
      final rawCurrent = json['current'];
      final rawHistory = json['history'];
      final parsedHistory = rawHistory is List
          ? rawHistory
                .whereType<Map<String, dynamic>>()
                .map(UserContextModel.fromJson)
                .toList()
          : const <UserContextModel>[];

      return UserContextHistoryBundle(
        current: rawCurrent is Map<String, dynamic>
            ? UserContextModel.fromJson(rawCurrent)
            : null,
        history: parsedHistory,
        canUpdateRecommended: json['can_update_recommended'] == true,
        daysUntilNextUpdate: (json['days_until_next_update'] is int)
            ? json['days_until_next_update'] as int
            : int.tryParse('${json['days_until_next_update']}') ?? 0,
      );
    }

    // Backwards-compatible fallback if a flat UserContext object is returned.
    return UserContextHistoryBundle(
      current: UserContextModel.fromJson(json),
      history: const [],
      canUpdateRecommended: true,
      daysUntilNextUpdate: 0,
    );
  }
}
