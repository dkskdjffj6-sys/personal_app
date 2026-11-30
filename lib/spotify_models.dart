// [🎯 Effective Dart] 적용: const 생성자, /// 문서 주석, 불변 모델, factory fromJson 패턴, 안전한 타입 캐스팅

/// Spotify 사용자 프로필 정보 모델.
class SpotifyUserProfile {
  final String id;
  final String displayName;
  final String? imageUrl;

  const SpotifyUserProfile({
    required this.id,
    required this.displayName,
    this.imageUrl,
  });

  /// Spotify `/me` API JSON 응답으로부터 [SpotifyUserProfile] 객체를 생성합니다.
  factory SpotifyUserProfile.fromJson(Map<String, dynamic> json) {
    final images = json['images'] as List<dynamic>?;
    String? imageUrl;
    if (images != null && images.isNotEmpty) {
      final first = images.first;
      if (first is Map<String, dynamic>) {
        imageUrl = first['url'] as String?;
      }
    }

    return SpotifyUserProfile(
      id: (json['id'] ?? '').toString(),
      displayName: (json['display_name'] ?? '이름 없음').toString(),
      imageUrl: imageUrl,
    );
  }
}

/// Spotify 플레이리스트 요약 정보 모델.
class SpotifyPlaylistSummary {
  final String id;
  final String name;
  final String? imageUrl;
  final int totalTracks;

  const SpotifyPlaylistSummary({
    required this.id,
    required this.name,
    required this.totalTracks,
    this.imageUrl,
  });

  /// Spotify `/me/playlists` API JSON 응답의 개별 항목으로부터 [SpotifyPlaylistSummary] 객체를 생성합니다.
  factory SpotifyPlaylistSummary.fromJson(Map<String, dynamic> json) {
    final images = json['images'] as List<dynamic>?;
    String? imageUrl;
    if (images != null && images.isNotEmpty) {
      final first = images.first;
      if (first is Map<String, dynamic>) {
        imageUrl = first['url'] as String?;
      }
    }

    int total = 0;
    final tracksObj = json['tracks'] ?? json['items'];
    if (tracksObj is Map<String, dynamic>) {
      total = (tracksObj['total'] as num?)?.toInt() ?? 0;
    }

    return SpotifyPlaylistSummary(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '제목 없는 플레이리스트').toString(),
      totalTracks: total,
      imageUrl: imageUrl,
    );
  }
}

/// Spotify 아티스트 요약 정보 모델.
class SpotifyArtistSummary {
  final String id;
  final String name;
  final String? imageUrl;
  final List<String> genres;

  const SpotifyArtistSummary({
    required this.id,
    required this.name,
    required this.genres,
    this.imageUrl,
  });

  /// Spotify `/me/top/artists` API JSON 응답의 개별 항목으로부터 [SpotifyArtistSummary] 객체를 생성합니다.
  factory SpotifyArtistSummary.fromJson(Map<String, dynamic> json) {
    final images = json['images'] as List<dynamic>?;
    String? imageUrl;
    if (images != null && images.isNotEmpty) {
      final first = images.first;
      if (first is Map<String, dynamic>) {
        imageUrl = first['url'] as String?;
      }
    }

    final rawGenres = json['genres'] as List<dynamic>? ?? [];
    final genres = rawGenres.map((e) => e.toString()).toList();

    return SpotifyArtistSummary(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '알 수 없는 아티스트').toString(),
      genres: genres,
      imageUrl: imageUrl,
    );
  }
}
