import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'matching.dart';

// [🎯 Effective Dart] 적용: /// 문서 주석, const 생성자, factory fromJson 패턴, 로컬 타입 추론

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

  /// [SavedTrack]을 JSON 맵으로 직렬화합니다.
  Map<String, dynamic> toJson() => {
    'id': id,
    'ownerName': ownerName,
    'playlistName': playlistName,
    'title': track.title,
    'artist': track.artist,
    'savedAt': savedAt.toIso8601String(),
  };

  /// JSON 맵에서 [SavedTrack] 인스턴스를 복원합니다.
  factory SavedTrack.fromJson(Map<String, dynamic> json) {
    final savedAtRaw = (json['savedAt'] ?? '').toString();
    return SavedTrack(
      id: (json['id'] ?? '').toString(),
      ownerName: (json['ownerName'] ?? '').toString(),
      playlistName: (json['playlistName'] ?? '').toString(),
      track: SampleTrack(
        (json['title'] ?? '').toString(),
        (json['artist'] ?? '').toString(),
      ),
      savedAt: DateTime.tryParse(savedAtRaw) ?? DateTime.now(),
    );
  }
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

  /// 일부 필드를 변경한 새 [SavedFolder] 복사본을 반환합니다.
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

  /// [SavedFolder]을 JSON 맵으로 직렬화합니다.
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'isSpotifyPlaylist': isSpotifyPlaylist,
    'tracks': tracks.map((t) => t.toJson()).toList(growable: false),
  };

  /// JSON 맵에서 [SavedFolder] 인스턴스를 복원합니다.
  factory SavedFolder.fromJson(Map<String, dynamic> json) {
    final rawTracks = json['tracks'];
    final tracks = <SavedTrack>[];
    if (rawTracks is List<dynamic>) {
      for (final item in rawTracks) {
        if (item is Map<String, dynamic>) {
          tracks.add(SavedTrack.fromJson(item));
        }
      }
    }

    return SavedFolder(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      isSpotifyPlaylist: json['isSpotifyPlaylist'] == true,
      tracks: List.unmodifiable(tracks),
    );
  }
}

/// 내가 저장한 플레이리스트 폴더와 곡 목록을 관리하고 로컬에 영속 저장하는 저장소.
class PlaylistStore extends ChangeNotifier {
  /// 로컬 저장소(`SharedPreferences`)에 사용하는 키.
  static const String storageKey = 'spotichat_saved_folders_v1';

  /// 앱 전역에서 공유하는 기본 [PlaylistStore] 인스턴스.
  static final PlaylistStore instance = PlaylistStore();

  final Future<SharedPreferences> Function() _prefsProvider;
  final List<SavedFolder> _folders = [];

  /// [PlaylistStore] 인스턴스를 생성합니다.
  PlaylistStore({
    Future<SharedPreferences> Function()? prefsProvider,
  }) : _prefsProvider = prefsProvider ?? SharedPreferences.getInstance;

  /// 앱에 생성되었거나 연결된 모든 폴더 (곡이 0개여도 내 Spotify 플레이리스트·새 폴더 포함).
  List<SavedFolder> get folders => List.unmodifiable(_folders);

  /// Spotify 플레이리스트가 하나 이상 등록되어 있는지 여부.
  bool get hasSpotifyPlaylists => _folders.any((f) => f.isSpotifyPlaylist);

  /// 곡이 1개 이상 저장된 폴더만 반환합니다.
  List<SavedFolder> get nonEmptyFolders =>
      _folders.where((f) => f.tracks.isNotEmpty).toList(growable: false);

  /// 모든 폴더에 저장된 곡 목록.
  List<SavedTrack> get savedTracks =>
      _folders.expand((f) => f.tracks).toList(growable: false);

  /// 트랙의 고유 식별자를 생성합니다.
  static String trackId(
    String ownerName,
    String playlistName,
    SampleTrack track,
  ) =>
      '$ownerName::$playlistName::${track.title}::${track.artist}';

  /// 로컬 저장소에서 저장된 폴더 및 곡 목록을 불러옵니다.
  Future<void> load() async {
    try {
      final prefs = await _prefsProvider();
      final raw = prefs.getString(storageKey);
      if (raw == null || raw.isEmpty) return;

      final decoded = jsonDecode(raw);
      if (decoded is! List<dynamic>) return;

      final loaded = <SavedFolder>[];
      for (final item in decoded) {
        if (item is Map<String, dynamic>) {
          final folder = SavedFolder.fromJson(item);
          if (folder.id.isNotEmpty && folder.name.isNotEmpty) {
            loaded.add(folder);
          }
        }
      }

      _folders
        ..clear()
        ..addAll(loaded);
      notifyListeners();
    } catch (_) {
      // 손상된 로컬 데이터나 테스트 환경 미초기화 시 안전하게 무시합니다.
    }
  }

  Future<void> _persist() async {
    try {
      final prefs = await _prefsProvider();
      final encoded = jsonEncode(
        _folders.map((f) => f.toJson()).toList(growable: false),
      );
      await prefs.setString(storageKey, encoded);
    } catch (_) {
      // 플랫폼 채널이 없는 순수 단위 테스트 환경에서는 인메모리 동작을 유지합니다.
    }
  }

  /// 로그인 시 불러온 내 Spotify 플레이리스트를 저장 대상 폴더로 등록합니다.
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

    // 사용자가 직접 만든 새 폴더들은 유지합니다.
    for (final f in _folders) {
      if (!f.isSpotifyPlaylist) {
        next.add(f);
      }
    }

    _folders
      ..clear()
      ..addAll(next);
    notifyListeners();
    unawaited(_persist());
  }

  /// 새 플레이리스트 폴더를 만듭니다. 같은 이름의 로컬 폴더가 있으면 기존 폴더를 반환합니다.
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
    unawaited(_persist());
    return folder;
  }

  /// 지정한 곡이 어떤 폴더에든 저장되어 있는지 여부를 반환합니다.
  bool isTrackSaved(
    String ownerName,
    String playlistName,
    SampleTrack track,
  ) {
    final id = trackId(ownerName, playlistName, track);
    return _folders.any((f) => f.tracks.any((t) => t.id == id));
  }

  /// 특정 플레이리스트에서 저장된 고유 곡 수를 반환합니다.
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

  /// 지정한 폴더에 여러 곡을 저장하고, 새로 추가된 곡 목록을 반환합니다.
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
      unawaited(_persist());
    }
    return added;
  }

  /// 지정한 폴더에서 [trackId]에 해당하는 곡을 삭제합니다.
  void removeTrackFromFolder(String folderId, String trackId) {
    final idx = _folders.indexWhere((f) => f.id == folderId);
    if (idx == -1) return;

    final folder = _folders[idx];
    final nextTracks =
        folder.tracks.where((t) => t.id != trackId).toList(growable: false);
    if (nextTracks.length == folder.tracks.length) return;

    _folders[idx] = folder.copyWith(tracks: List.unmodifiable(nextTracks));
    notifyListeners();
    unawaited(_persist());
  }

  /// 로컬에서 생성한 폴더를 삭제합니다.
  void removeFolder(String folderId) {
    final before = _folders.length;
    _folders.removeWhere((f) => f.id == folderId && !f.isSpotifyPlaylist);
    if (_folders.length != before) {
      notifyListeners();
      unawaited(_persist());
    }
  }

  /// 모든 폴더와 저장된 곡을 초기화합니다.
  void clear() {
    if (_folders.isEmpty) return;
    _folders.clear();
    notifyListeners();
    unawaited(_persist());
  }
}
