import '../core/api_client.dart';
import '../models/story_chapter.dart';

class StoryService {
  StoryService(this._apiClient);

  final ApiClient _apiClient;

  Future<List<StoryChapterModel>> getChapters() async {
    final response = await _apiClient.get('/story-chapters');
    final data = response.data as Map<String, dynamic>;
    final rawList = data['data'];
    if (rawList is! List) return const [];

    return rawList
        .whereType<Map<String, dynamic>>()
        .map(StoryChapterModel.fromJson)
        .toList();
  }
}
