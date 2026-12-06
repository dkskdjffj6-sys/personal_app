import 'dart:convert';

import 'package:flutter_appauth/flutter_appauth.dart';
import 'package:http/http.dart' as http;

class SpotifyService {
  // 여기만 바꾸세요: Spotify 대시보드 Settings의 Client ID
  static const String clientId = 'a4808c3c3aaf4805b6bb8aa205f88507';
  static const String redirectUri = 'com.example.tunemate://callback';

  static const List<String> _scopes = [
    'user-read-private',
    'user-top-read',
    'playlist-read-private',
    'playlist-read-collaborative',
  ];

  final FlutterAppAuth _appAuth = const FlutterAppAuth();
  String? _accessToken;

  bool get isLoggedIn => _accessToken != null;

  Future<void> login() async {
    final result = await _appAuth.authorizeAndExchangeCode(
      AuthorizationTokenRequest(
        clientId,
        redirectUri,
        serviceConfiguration: const AuthorizationServiceConfiguration(
          authorizationEndpoint: 'https://accounts.spotify.com/authorize',
          tokenEndpoint: 'https://accounts.spotify.com/api/token',
        ),
        scopes: _scopes,
        additionalParameters: {'show_dialog': 'true'},
      ),
    );
    _accessToken = result.accessToken;
    if (_accessToken == null) {
      throw Exception('액세스 토큰을 받지 못했어요.');
    }
  }

  void logout() {
    _accessToken = null;
  }

  Future<Map<String, dynamic>> _get(String path) async {
    final res = await http.get(
      Uri.parse('https://api.spotify.com/v1$path'),
      headers: {'Authorization': 'Bearer $_accessToken'},
    );
    if (res.statusCode != 200) {
      throw Exception('Spotify API 오류 (${res.statusCode}) - $path');
    }
    return jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getMe() => _get('/me');

  Future<List<dynamic>> getPlaylists() async {
    final data = await _get('/me/playlists?limit=20');
    return (data['items'] as List<dynamic>).where((e) => e != null).toList();
  }

  Future<List<dynamic>> getTopArtists() async {
    final data = await _get('/me/top/artists?limit=10&time_range=medium_term');
    return data['items'] as List<dynamic>;
  }

  /// 플레이리스트의 곡 목록(제목, 아티스트)을 조회한다.
  /// Spotify 2026 Web API 변경에 따라 `/items` 엔드포인트를 사용한다.
  Future<List<Map<String, String>>> getPlaylistTracks(
    String playlistId, {
    int limit = 20,
  }) async {
    final data = await _get('/playlists/$playlistId/items?limit=$limit');
    final items = (data['items'] as List<dynamic>? ?? []);
    final tracks = <Map<String, String>>[];

    for (final item in items) {
      final track = item?['item'] ?? item?['track'];
      if (track is! Map<String, dynamic>) continue;
      final title = (track['name'] ?? '').toString().trim();
      final artists = (track['artists'] as List<dynamic>? ?? [])
          .map((a) => (a?['name'] ?? '').toString().trim())
          .where((name) => name.isNotEmpty)
          .toList();
      if (title.isEmpty) continue;
      tracks.add({
        'title': title,
        'artist': artists.isEmpty ? '아티스트 미상' : artists.join(', '),
      });
    }
    return tracks;
  }

  /// 아티스트의 대표곡 목록을 조회한다.
  /// 개발 모드에서 `/artists/{id}/top-tracks`가 제한되므로 앨범 트랙을 우선 조회하고,
  /// 실패 시 내 자주 듣는 곡(`/me/top/tracks`)에서 해당 아티스트 곡을 추려 반환한다.
  Future<List<Map<String, String>>> getArtistTopTracks(
    String artistId, {
    String? artistName,
    int limit = 5,
  }) async {
    final tracks = <Map<String, String>>[];
    final seenTitles = <String>{};

    try {
      final albumsData = await _get(
        '/artists/$artistId/albums?include_groups=album,single&limit=5',
      );
      final albums = (albumsData['items'] as List<dynamic>? ?? []);
      for (final album in albums) {
        if (tracks.length >= limit) break;
        if (album is! Map<String, dynamic>) continue;
        final albumId = (album['id'] ?? '').toString();
        final albumName = (album['name'] ?? '').toString().trim();
        if (albumId.isEmpty) continue;

        final albumTracksData = await _get('/albums/$albumId/tracks?limit=3');
        final albumItems = (albumTracksData['items'] as List<dynamic>? ?? []);
        for (final t in albumItems) {
          if (tracks.length >= limit) break;
          if (t is! Map<String, dynamic>) continue;
          final title = (t['name'] ?? '').toString().trim();
          if (title.isEmpty || !seenTitles.add(title.toLowerCase())) continue;
          final artists = (t['artists'] as List<dynamic>? ?? [])
              .map((a) => (a?['name'] ?? '').toString().trim())
              .where((name) => name.isNotEmpty)
              .toList();
          tracks.add({
            'title': title,
            'artist': artists.isEmpty
                ? (artistName ?? '아티스트 미상')
                : artists.join(', '),
            'album': albumName,
          });
        }
      }
    } catch (_) {
      // 개발 모드 제한 시 아래 /me/top/tracks 폴백으로 이어간다.
    }

    if (tracks.isNotEmpty) return tracks;

    final topData = await _get('/me/top/tracks?limit=50&time_range=medium_term');
    final topItems = (topData['items'] as List<dynamic>? ?? []);
    final normalizedName = artistName?.trim().toLowerCase();

    for (final t in topItems) {
      if (tracks.length >= limit) break;
      if (t is! Map<String, dynamic>) continue;
      final rawArtists = (t['artists'] as List<dynamic>? ?? []);
      final matchesArtist = rawArtists.any((a) {
        if (a is! Map<String, dynamic>) return false;
        if ((a['id'] ?? '').toString() == artistId) return true;
        if (normalizedName != null && normalizedName.isNotEmpty) {
          return (a['name'] ?? '').toString().trim().toLowerCase() ==
              normalizedName;
        }
        return false;
      });
      if (!matchesArtist) continue;

      final title = (t['name'] ?? '').toString().trim();
      if (title.isEmpty || !seenTitles.add(title.toLowerCase())) continue;
      final albumName = (t['album']?['name'] ?? '').toString().trim();
      final artists = rawArtists
          .map((a) => (a?['name'] ?? '').toString().trim())
          .where((name) => name.isNotEmpty)
          .toList();
      tracks.add({
        'title': title,
        'artist': artists.isEmpty
            ? (artistName ?? '아티스트 미상')
            : artists.join(', '),
        'album': albumName,
      });
    }
    return tracks;
  }
}