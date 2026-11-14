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
}