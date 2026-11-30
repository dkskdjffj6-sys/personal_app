// [🎯 Effective Dart] 적용: const 생성자, DTO 모델 반환, /// 문서 주석, 불필요한 dynamic 제거, 예외 처리
import 'dart:convert';

import 'package:flutter_appauth/flutter_appauth.dart';
import 'package:http/http.dart' as http;

import 'spotify_models.dart';

/// Spotify Web API 연동 서비스.
///
/// OAuth 2.0 PKCE 인증 및 사용자 프로필, 플레이리스트, Top 아티스트 조회를 담당합니다.
class SpotifyService {
  // Spotify 대시보드 Settings의 Client ID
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

  /// Spotify 인증 창을 띄우고 인가 코드를 받아 액세스 토큰으로 교환합니다.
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
      ),
    );
    _accessToken = result.accessToken;
    if (_accessToken == null) {
      throw Exception('액세스 토큰을 받지 못했어요.');
    }
  }

  /// 저장된 세션 및 토큰을 비웁니다.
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

  /// 현재 로그인된 사용자의 프로필 정보를 조회합니다.
  Future<SpotifyUserProfile> getMe() async {
    final data = await _get('/me');
    return SpotifyUserProfile.fromJson(data);
  }

  /// 현재 사용자의 플레이리스트 목록을 조회합니다.
  Future<List<SpotifyPlaylistSummary>> getPlaylists() async {
    final data = await _get('/me/playlists?limit=20');
    final rawItems = data['items'] as List<dynamic>? ?? [];
    return rawItems
        .whereType<Map<String, dynamic>>()
        .map(SpotifyPlaylistSummary.fromJson)
        .toList();
  }

  /// 현재 사용자가 최근 자주 들은 아티스트 목록을 조회합니다.
  Future<List<SpotifyArtistSummary>> getTopArtists() async {
    final data = await _get('/me/top/artists?limit=10&time_range=medium_term');
    final rawItems = data['items'] as List<dynamic>? ?? [];
    return rawItems
        .whereType<Map<String, dynamic>>()
        .map(SpotifyArtistSummary.fromJson)
        .toList();
  }
}
