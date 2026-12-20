import '../core/api_client.dart';
import '../models/daily_checkin.dart';
import '../models/daily_message.dart';
import '../models/inspiration_item.dart';
import '../models/lesson.dart';

class DailyProgressService {
  DailyProgressService(this._apiClient);

  final ApiClient _apiClient;

  Future<DailyMessageModel> getTodayMessage() async {
    final response = await _apiClient.get('/daily-message');
    final map = _extractObject(response.data);
    return DailyMessageModel.fromJson(map);
  }

  Future<List<LessonModel>> getLessons() async {
    final response = await _apiClient.get('/lessons');
    final data = response.data;
    final rawList = data is Map<String, dynamic> ? data['data'] : data;
    if (rawList is! List) return const [];
    return rawList
        .whereType<Map<String, dynamic>>()
        .map(LessonModel.fromJson)
        .toList();
  }

  Future<List<InspirationItemModel>> getDailyMedia() async {
    final response = await _apiClient.get('/daily-media');
    final data = response.data;
    final rawList = data is Map<String, dynamic> ? data['data'] : data;
    if (rawList is! List) return const [];
    return rawList.whereType<Map<String, dynamic>>().map((raw) {
      final normalized = Map<String, dynamic>.from(raw);
      normalized['type'] = 'video';
      final contentText = normalized['content']?.toString().trim() ?? '';
      if (contentText.isNotEmpty) {
        normalized['summary'] = contentText;
      }
      return InspirationItemModel.fromJson(normalized);
    }).toList();
  }

  Future<DailyMessageModel> toggleFavorite(int dailyMessageId) async {
    final response = await _apiClient.patch(
      '/daily-message/$dailyMessageId/favorite',
    );
    final map = _extractObject(response.data);
    return DailyMessageModel.fromJson(map);
  }

  Future<List<DailyCheckinModel>> getCheckins({int limit = 30}) async {
    final response = await _apiClient.get(
      '/checkins',
      queryParameters: {'limit': limit},
    );
    final data = response.data;
    final rawList = data is Map<String, dynamic> ? data['data'] : data;
    if (rawList is! List) return const [];
    return rawList
        .whereType<Map<String, dynamic>>()
        .map(DailyCheckinModel.fromJson)
        .toList();
  }

  Future<DailyCheckinModel> storeCheckin({
    required String mood,
    String? note,
    DateTime? checkinDate,
  }) async {
    final localDate = checkinDate ?? DateTime.now();
    final y = localDate.year.toString().padLeft(4, '0');
    final m = localDate.month.toString().padLeft(2, '0');
    final d = localDate.day.toString().padLeft(2, '0');

    final trimmedNote = (note ?? '').trim();
    final payload = <String, dynamic>{
      'mood': mood.trim(),
      'note': trimmedNote.isEmpty ? null : trimmedNote,
      'checkin_date': '$y-$m-$d',
    };

    final response = await _apiClient.post('/checkins', data: payload);
    final map = _extractObject(response.data);
    return DailyCheckinModel.fromJson(map);
  }

  Map<String, dynamic> _extractObject(dynamic raw) {
    if (raw is Map<String, dynamic>) {
      final inner = raw['data'];
      if (inner is Map<String, dynamic>) {
        return inner;
      }
      return raw;
    }
    throw const ApiException(
      message: 'Respuesta inesperada del servidor. Intenta nuevamente.',
    );
  }
}
