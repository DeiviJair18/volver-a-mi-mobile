import '../core/api_client.dart';

class ChallengeItem {
  const ChallengeItem({
    this.id,
    required this.day,
    required this.title,
    required this.description,
    this.isCompleted = false,
    this.completedAt,
    this.source = 'default',
  });

  final int? id;
  final int day;
  final String title;
  final String description;
  final bool isCompleted;
  final DateTime? completedAt;
  final String source;

  factory ChallengeItem.fromJson(Map<String, dynamic> json) {
    return ChallengeItem(
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse('${json['id'] ?? ''}'),
      day: json['day_number'] is int
          ? json['day_number'] as int
          : int.tryParse('${json['day_number'] ?? json['day'] ?? 1}') ?? 1,
      title: (json['title'] as String? ?? '').trim(),
      description: (json['description'] as String? ?? '').trim(),
      isCompleted: json['is_completed'] == true,
      completedAt: json['completed_at'] is String
          ? DateTime.tryParse(json['completed_at'] as String)
          : null,
      source: (json['source'] as String? ?? 'default').trim(),
    );
  }

  ChallengeItem copyWith({
    int? id,
    int? day,
    String? title,
    String? description,
    bool? isCompleted,
    DateTime? completedAt,
    String? source,
  }) {
    return ChallengeItem(
      id: id ?? this.id,
      day: day ?? this.day,
      title: title ?? this.title,
      description: description ?? this.description,
      isCompleted: isCompleted ?? this.isCompleted,
      completedAt: completedAt ?? this.completedAt,
      source: source ?? this.source,
    );
  }
}

class ChallengesBundle {
  const ChallengesBundle({required this.items, required this.source});

  final List<ChallengeItem> items;
  final String source;

  bool get isPersonalized => source == 'ai';
}

class ChallengesService {
  ChallengesService(this._apiClient);

  final ApiClient _apiClient;

  Future<ChallengesBundle> getChallenges() async {
    final response = await _apiClient.get('/challenges');
    return _parseBundle(response.data);
  }

  Future<ChallengesBundle> generateChallenges({
    bool resetProgress = false,
  }) async {
    final response = await _apiClient.post(
      '/challenges/generate',
      data: {'reset_progress': resetProgress},
    );
    return _parseBundle(response.data);
  }

  Future<ChallengeItem> toggleChallenge(int challengeId) async {
    final response = await _apiClient.patch('/challenges/$challengeId/toggle');
    final data = response.data;
    if (data is Map<String, dynamic>) {
      final inner = data['data'] is Map<String, dynamic>
          ? data['data'] as Map<String, dynamic>
          : data;
      return ChallengeItem.fromJson(inner);
    }
    throw const ApiException(
      message: 'No pudimos actualizar el estado del reto.',
    );
  }

  ChallengesBundle _parseBundle(dynamic raw) {
    if (raw is Map<String, dynamic>) {
      final rawItems = raw['data'];
      final items = rawItems is List
          ? rawItems
                .whereType<Map<String, dynamic>>()
                .map(ChallengeItem.fromJson)
                .toList()
          : <ChallengeItem>[];
      items.sort((a, b) => a.day.compareTo(b.day));
      final source = (raw['source'] as String?)?.trim();
      final resolvedSource = (source != null && source.isNotEmpty)
          ? source
          : (items.isNotEmpty ? items.first.source : 'default');
      return ChallengesBundle(items: items, source: resolvedSource);
    }
    return const ChallengesBundle(items: [], source: 'default');
  }
}
