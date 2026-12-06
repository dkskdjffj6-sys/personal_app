import 'package:flutter/foundation.dart';

import 'matching.dart';

/// 다른 사용자의 플레이리스트에서 사용자가 선택해 저장한 곡.
class SavedTrack {
  final String id;
  final String ownerName;
  final String playlistName;
  final SampleTrack track;
  final DateTime savedAt;

  const SavedTrack({
    required this.id,
    required this.ownerName,
    required this.playlistName,
    required this.track,
    required this.savedAt,
  });
}

/// 저장된 곡들을 담는 플레이리스트 폴더 (기존 내 Spotify 플레이리스트 또는 새 폴더).
class SavedFolder {
  final String id;
  final String name;
  final bool isSpotifyPlaylist;
  final List<SavedTrack> tracks;

  const SavedFolder({
    required this.id,
    required this.name,
    required this.isSpotifyPlaylist,
    this.tracks = const [],
  });

  SavedFolder copyWith({
    String? name,
    List<SavedTrack>? tracks,
  }) {
    return SavedFolder(
      id: id,
      name: name ?? this.name,
      isSpotifyPlaylist: isSpotifyPlaylist,
      tracks: tracks ?? this.tracks,
    );
  }
}

/// 내가 저장한 플레이리스트 폴더와 곡 목록을 관리하는 인메모리 저장소.
class PlaylistStore extends ChangeNotifier {
  static final PlaylistStore instance = PlaylistStore();

  final List<SavedFolder> _folders = [];

  /// 앱에 생성되었거나 연결된 모든 폴더 (곡이 0개여도 내 Spotify 플레이리스트·새 폴더 포함).
  List<SavedFolder> get folders => List.unmodifiable(_folders);

  bool get hasSpotifyPlaylists => _folders.any((f) => f.isSpotifyPlaylist);

  /// 곡이 1개 이상 저장된 폴더만 반환한다.
  List<SavedFolder> get nonEmptyFolders =>
      _folders.where((f) => f.tracks.isNotEmpty).toList(growable: false);

  /// 모든 폴더에 저장된 곡 목록.
  List<SavedTrack> get savedTracks =>
      _folders.expand((f) => f.tracks).toList(growable: false);

  static String trackId(
    String ownerName,
    String playlistName,
    SampleTrack track,
  ) =>
      '$ownerName::$playlistName::${track.title}::${track.artist}';

  /// 로그인 시 불러온 내 Spotify 플레이리스트를 저장 대상 폴더로 등록한다.
  void setMySpotifyPlaylists(List<dynamic> playlists) {
    final existingById = {for (final f in _folders) f.id: f};
    final next = <SavedFolder>[];

    for (final item in playlists) {
      if (item is! Map<String, dynamic>) continue;
      final rawId = (item['id'] ?? '').toString().trim();
      final name = (item['name'] ?? '').toString().trim();
      if (name.isEmpty) continue;
      final folderId = 'spotify:${rawId.isNotEmpty ? rawId : name}';
      final prev = existingById[folderId];
      next.add(
        SavedFolder(
          id: folderId,
          name: name,
          isSpotifyPlaylist: true,
          tracks: prev?.tracks ?? const [],
        ),
      );
    }

    // 사용자가 직접 만든 새 폴더들은 유지한다.
    for (final f in _folders) {
      if (!f.isSpotifyPlaylist) {
        next.add(f);
      }
    }

    _folders
      ..clear()
      ..addAll(next);
    notifyListeners();
  }

  /// 새 플레이리스트 폴더를 만든다. 같은 이름의 로컬 폴더가 있으면 기존 폴더를 반환한다.
  SavedFolder createFolder(String name) {
    final trimmed = name.trim();
    final existing = _folders.where(
      (f) => !f.isSpotifyPlaylist && f.name.toLowerCase() == trimmed.toLowerCase(),
    );
    if (existing.isNotEmpty) {
      return existing.first;
    }

    final folder = SavedFolder(
      id: 'local:${DateTime.now().microsecondsSinceEpoch}_$trimmed',
      name: trimmed,
      isSpotifyPlaylist: false,
      tracks: const [],
    );
    _folders.insert(0, folder);
    notifyListeners();
    return folder;
  }

  bool isTrackSaved(
    String ownerName,
    String playlistName,
    SampleTrack track,
  ) {
    final id = trackId(ownerName, playlistName, track);
    return _folders.any((f) => f.tracks.any((t) => t.id == id));
  }

  int savedCountInPlaylist(String ownerName, String playlistName) {
    final seen = <String>{};
    for (final f in _folders) {
      for (final t in f.tracks) {
        if (t.ownerName == ownerName && t.playlistName == playlistName) {
          seen.add(t.id);
        }
      }
    }
    return seen.length;
  }

  /// 지정한 폴더에 여러 곡을 저장하고, 새로 추가된 곡 목록을 반환한다.
  List<SampleTrack> saveTracksToFolder({
    required String folderId,
    required String ownerName,
    required String playlistName,
    required List<SampleTrack> tracks,
  }) {
    final idx = _folders.indexWhere((f) => f.id == folderId);
    if (idx == -1) return const [];

    final folder = _folders[idx];
    final current = List<SavedTrack>.from(folder.tracks);
    final added = <SampleTrack>[];

    for (final track in tracks) {
      final id = trackId(ownerName, playlistName, track);
      if (current.any((item) => item.id == id)) continue;
      current.insert(
        0,
        SavedTrack(
          id: id,
          ownerName: ownerName,
          playlistName: playlistName,
          track: track,
          savedAt: DateTime.now(),
        ),
      );
      added.add(track);
    }

    if (added.isNotEmpty) {
      _folders[idx] = folder.copyWith(tracks: List.unmodifiable(current));
      notifyListeners();
    }
    return added;
  }

  void removeTrackFromFolder(String folderId, String trackId) {
    final idx = _folders.indexWhere((f) => f.id == folderId);
    if (idx == -1) return;

    final folder = _folders[idx];
    final nextTracks =
        folder.tracks.where((t) => t.id != trackId).toList(growable: false);
    if (nextTracks.length == folder.tracks.length) return;

    _folders[idx] = folder.copyWith(tracks: List.unmodifiable(nextTracks));
    notifyListeners();
  }

  void removeFolder(String folderId) {
    final before = _folders.length;
    _folders.removeWhere((f) => f.id == folderId && !f.isSpotifyPlaylist);
    if (_folders.length != before) {
      notifyListeners();
    }
  }

  void clear() {
    if (_folders.isEmpty) return;
    _folders.clear();
    notifyListeners();
  }
}
