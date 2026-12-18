import '../core/api_client.dart';
import '../models/daily_checkin.dart';
import '../models/daily_message.dart';

class DailyProgressService {
  DailyProgressService(this._apiClient);

  final ApiClient _apiClient;

  Future<DailyMessageModel> getTodayMessage() async {
    final response = await _apiClient.get('/daily-message');
    return DailyMessageModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<DailyMessageModel> toggleFavorite(int dailyMessageId) async {
    final response = await _apiClient.patch(
      '/daily-message/$dailyMessageId/favorite',
    );
    return DailyMessageModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<List<DailyCheckinModel>> getCheckins({int limit = 30}) async {
    final response = await _apiClient.get(
      '/checkins',
      queryParameters: {'limit': limit},
    );
    final data = response.data as Map<String, dynamic>;
    final rawList = data['data'];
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
    final payload = <String, dynamic>{
      'mood': mood,
      if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
    };

    if (checkinDate != null) {
      final y = checkinDate.year.toString().padLeft(4, '0');
      final m = checkinDate.month.toString().padLeft(2, '0');
      final d = checkinDate.day.toString().padLeft(2, '0');
      payload['checkin_date'] = '$y-$m-$d';
    }

    final response = await _apiClient.post('/checkins', data: payload);
    return DailyCheckinModel.fromJson(response.data as Map<String, dynamic>);
  }
}
