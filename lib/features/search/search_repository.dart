import '../../core/network/api_client.dart';
import '../../shared/models/paginated.dart';
import '../../shared/models/provider_summary.dart';

/// `GET /search?keyword=…&page=…` (ApiClient adds `lang`). The backend
/// matches Arabic and English fields whatever the UI language is; `lang`
/// only picks the language of the returned names.
class SearchRepository {
  SearchRepository([ApiClient? client]) : _client = client ?? ApiClient.instance;

  final ApiClient _client;

  Future<Paginated<ProviderSummary>> search(String keyword, {int page = 1}) async {
    final json = await _client.get('/search', query: {
      'keyword': keyword,
      if (page > 1) 'page': page,
    });
    return Paginated.fromJson(
      json as Map<String, dynamic>,
      ProviderSummary.fromJson,
    );
  }
}
