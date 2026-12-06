import 'package:flutter_test/flutter_test.dart';
import 'package:personal_app/spotify_models.dart';

void main() {
  group('Spotify DTO Models 역직렬화 테스트', () {
    test('SpotifyUserProfile.fromJson 파싱 및 fallback 검증', () {
      final json = {
        'id': 'user_123',
        'display_name': '음악애호가',
        'images': [
          {'url': 'https://example.com/profile.jpg'}
        ],
      };

      final profile = SpotifyUserProfile.fromJson(json);
      expect(profile.id, 'user_123');
      expect(profile.displayName, '음악애호가');
      expect(profile.imageUrl, 'https://example.com/profile.jpg');

      final emptyJson = <String, dynamic>{};
      final fallbackProfile = SpotifyUserProfile.fromJson(emptyJson);
      expect(fallbackProfile.displayName, '이름 없음');
      expect(fallbackProfile.imageUrl, isNull);
    });

    test('SpotifyPlaylistSummary.fromJson 파싱 검증', () {
      final json = {
        'id': 'pl_001',
        'name': '새벽 드라이브',
        'images': [
          {'url': 'https://example.com/cover.jpg'}
        ],
        'tracks': {'total': 18},
      };

      final playlist = SpotifyPlaylistSummary.fromJson(json);
      expect(playlist.id, 'pl_001');
      expect(playlist.name, '새벽 드라이브');
      expect(playlist.totalTracks, 18);
      expect(playlist.imageUrl, 'https://example.com/cover.jpg');
    });

    test('SpotifyArtistSummary.fromJson 파싱 검증', () {
      final json = {
        'id': 'art_001',
        'name': 'YOASOBI',
        'genres': ['j-pop', 'anime'],
        'images': [
          {'url': 'https://example.com/artist.jpg'}
        ],
      };

      final artist = SpotifyArtistSummary.fromJson(json);
      expect(artist.id, 'art_001');
      expect(artist.name, 'YOASOBI');
      expect(artist.genres, ['j-pop', 'anime']);
      expect(artist.imageUrl, 'https://example.com/artist.jpg');
    });
  });
}
