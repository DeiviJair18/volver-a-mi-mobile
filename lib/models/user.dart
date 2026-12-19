class UserModel {
  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    this.role = 'user',
    this.avatarUrl,
    this.gender,
    this.age,
    this.breakupTimeframe,
    this.journeyStartDate,
    this.daysSinceStart,
    this.daysUntilStart = 0,
    this.hasOnboarding = false,
    this.onboardingCompletedAt,
    this.consentAcceptedAt,
    this.createdAt,
  });

  final int id;
  final String name;
  final String email;
  final String role;
  final String? avatarUrl;
  final String? gender;
  final int? age;
  final String? breakupTimeframe;
  final DateTime? journeyStartDate;
  final int? daysSinceStart;
  final int daysUntilStart;
  final bool hasOnboarding;
  final DateTime? onboardingCompletedAt;
  final DateTime? consentAcceptedAt;
  final DateTime? createdAt;

  bool get isOnboardingCompleted =>
      onboardingCompletedAt != null || hasOnboarding;

  String get firstName {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      return 'tú';
    }
    return trimmed.split(RegExp(r'\s+')).first;
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final onboardingAt = _parseDateTime(json['onboarding_completed_at']);
    return UserModel(
      id: _parseInt(json['id']) ?? 0,
      name: (json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      role: (json['role'] ?? 'user').toString(),
      avatarUrl: json['avatar_url'] as String?,
      gender: json['gender'] as String?,
      age: _parseInt(json['age']),
      breakupTimeframe: json['breakup_timeframe'] as String?,
      journeyStartDate: _parseDateTime(json['journey_start_date']),
      daysSinceStart: _parseInt(json['days_since_start']),
      daysUntilStart: _parseInt(json['days_until_start']) ?? 0,
      hasOnboarding: (json['has_onboarding'] as bool?) ?? (onboardingAt != null),
      onboardingCompletedAt: onboardingAt,
      consentAcceptedAt: _parseDateTime(json['consent_accepted_at']),
      createdAt: _parseDateTime(json['created_at']),
    );
  }

  UserModel copyWith({
    String? name,
    String? email,
    String? avatarUrl,
    String? gender,
    int? age,
    String? breakupTimeframe,
    DateTime? journeyStartDate,
    int? daysSinceStart,
    int? daysUntilStart,
    bool? hasOnboarding,
    DateTime? onboardingCompletedAt,
    DateTime? consentAcceptedAt,
  }) {
    return UserModel(
      id: id,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      gender: gender ?? this.gender,
      age: age ?? this.age,
      breakupTimeframe: breakupTimeframe ?? this.breakupTimeframe,
      journeyStartDate: journeyStartDate ?? this.journeyStartDate,
      daysSinceStart: daysSinceStart ?? this.daysSinceStart,
      daysUntilStart: daysUntilStart ?? this.daysUntilStart,
      hasOnboarding: hasOnboarding ?? this.hasOnboarding,
      onboardingCompletedAt:
          onboardingCompletedAt ?? this.onboardingCompletedAt,
      consentAcceptedAt: consentAcceptedAt ?? this.consentAcceptedAt,
      createdAt: createdAt,
    );
  }

  static int? _parseInt(Object? value) {
    if (value == null) return null;
    if (value is int) return value;
    return int.tryParse(value.toString());
  }

  static DateTime? _parseDateTime(Object? value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }
}
