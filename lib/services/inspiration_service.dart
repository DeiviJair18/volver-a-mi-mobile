import '../core/api_client.dart';
import '../models/inspiration_item.dart';

class InspirationService {
  InspirationService(this._apiClient);

  final ApiClient _apiClient;

  Future<List<InspirationItemModel>> getItems({String? type}) async {
    final query = <String, dynamic>{};
    if (type != null && type.trim().isNotEmpty) {
      query['type'] = type.trim();
    }

    final response = await _apiClient.get(
      '/inspiration',
      queryParameters: query.isEmpty ? null : query,
    );

    final data = response.data as Map<String, dynamic>;
    final rawList = data['data'];
    if (rawList is! List) return const [];

    return rawList
        .whereType<Map<String, dynamic>>()
        .map(InspirationItemModel.fromJson)
        .toList();
  }

  Future<InspirationItemModel> getItemDetail(int id) async {
    final response = await _apiClient.get('/inspiration/$id');
    return InspirationItemModel.fromJson(
      response.data as Map<String, dynamic>,
    );
  }
}
