import 'dart:convert';

import 'package:http/http.dart' as http;

// [🎯 Effective Dart] 적용: /// 문서 주석, 타입 추론, 선택적 매개변수, null-aware 연산자
/// iTunes Search API를 통해 곡의 30초 미리듣기 URL을 조회하는 서비스.
class ItunesPreviewService {
  static final Uri _searchEndpoint = Uri.parse(
    'https://itunes.apple.com/search',
  );

  final http.Client _client;
  final Map<String, String?> _cache = {};

  /// [ItunesPreviewService] 인스턴스를 생성합니다.
  ItunesPreviewService({http.Client? client})
    : _client = client ?? http.Client();

  /// 곡 제목([title])과 아티스트([artist])에 해당하는 30초 미리듣기 URL을 반환합니다.
  ///
  /// 예시 곡(`예시 곡 ...`)인 경우 아티스트명으로 검색해 해당 아티스트의 대표곡 미리듣기를 반환합니다.
  Future<String?> fetchPreviewUrl({
    required String title,
    required String artist,
  }) async {
    final normalizedTitle = title.trim();
    final normalizedArtist = artist.trim();
    if (normalizedTitle.isEmpty && normalizedArtist.isEmpty) {
      return null;
    }

    final cacheKey = '$normalizedTitle|$normalizedArtist';
    if (_cache.containsKey(cacheKey)) {
      return _cache[cacheKey];
    }

    final isPlaceholderTitle =
        normalizedTitle.isEmpty || normalizedTitle.startsWith('예시 곡');

    String? previewUrl;
    if (isPlaceholderTitle) {
      previewUrl = await _searchPreviewUrl(
        term: normalizedArtist,
        preferredArtist: normalizedArtist,
      );
    } else {
      previewUrl = await _searchPreviewUrl(
        term: '$normalizedTitle $normalizedArtist'.trim(),
        preferredArtist: normalizedArtist,
      );
    }

    _cache[cacheKey] = previewUrl;
    return previewUrl;
  }

  Future<String?> _searchPreviewUrl({
    required String term,
    required String preferredArtist,
  }) async {
    if (term.isEmpty) return null;

    final uri = _searchEndpoint.replace(
      queryParameters: {
        'term': term,
        'entity': 'song',
        'limit': '5',
      },
    );

    final response = await _client
        .get(uri)
        .timeout(const Duration(seconds: 8));
    if (response.statusCode != 200) {
      throw Exception('iTunes API 요청 실패 (${response.statusCode})');
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map<String, dynamic>) return null;

    final results = decoded['results'];
    if (results is! List<dynamic> || results.isEmpty) return null;

    final lowerArtist = preferredArtist.toLowerCase();
    String? fallbackUrl;

    for (final item in results) {
      if (item is! Map<String, dynamic>) continue;
      final previewUrl = (item['previewUrl'] ?? '').toString().trim();
      if (previewUrl.isEmpty) continue;

      fallbackUrl ??= previewUrl;
      final itemArtist = (item['artistName'] ?? '').toString().toLowerCase();
      if (lowerArtist.isNotEmpty && itemArtist.contains(lowerArtist)) {
        return previewUrl;
      }
    }

    return fallbackUrl;
  }
}
