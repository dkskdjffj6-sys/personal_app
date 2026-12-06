import 'package:supabase_flutter/supabase_flutter.dart';

import 'matching.dart';

/// Supabase에 저장된 실시간 채팅 메시지.
class RealtimeMessage {
  final int id;
  final String senderId;
  final String text;
  final DateTime createdAt;

  const RealtimeMessage({
    required this.id,
    required this.senderId,
    required this.text,
    required this.createdAt,
  });
}

/// Supabase DB 및 Realtime 연동을 담당하는 저장소.
class SupabaseRepository {
  final SupabaseClient? _injectedClient;

  SupabaseRepository({SupabaseClient? client}) : _injectedClient = client;

  SupabaseClient get _client => _injectedClient ?? Supabase.instance.client;

  /// 두 사용자의 Spotify ID로 중복 없는 채팅방 ID를 만든다.
  static String roomIdFor(String a, String b) {
    final pair = [a.trim(), b.trim()]..sort();
    return '${pair[0]}_${pair[1]}';
  }

  /// 빠른 프로토타입용 익명 세션을 보장한다.
  Future<void> ensureSignedIn() async {
    if (_client.auth.currentSession == null) {
      await _client.auth.signInAnonymously();
    }
  }

  /// 로그인한 내 프로필·아티스트·플레이리스트를 Supabase에 동기화한다.
  Future<void> syncMyProfile({
    required String spotifyId,
    required String displayName,
    String? avatarUrl,
    required List<String> topArtists,
    required List<SamplePlaylist> playlists,
  }) async {
    await ensureSignedIn();

    final now = DateTime.now().toUtc().toIso8601String();
    await _client.from('users').upsert({
      'spotify_id': spotifyId,
      'display_name': displayName,
      'avatar_url': avatarUrl,
      'top_artists': topArtists,
      'updated_at': now,
    });

    if (playlists.isNotEmpty) {
      final rows = playlists
          .map(
            (p) => {
              'id': '${spotifyId}_${p.name}',
              'owner_spotify_id': spotifyId,
              'name': p.name,
              'tracks': p.tracks
                  .map((t) => {'title': t.title, 'artist': t.artist})
                  .toList(),
              'updated_at': now,
            },
          )
          .toList();
      await _client.from('user_playlists').upsert(rows);
    }
  }

  /// 나를 제외한 실제 사용자와 플레이리스트 목록을 불러온다.
  Future<List<SampleUser>> fetchOtherUsers(String mySpotifyId) async {
    await ensureSignedIn();

    final usersRows = await _client
        .from('users')
        .select('spotify_id, display_name, top_artists')
        .neq('spotify_id', mySpotifyId)
        .order('updated_at', ascending: false);

    final playlistRows = await _client
        .from('user_playlists')
        .select('owner_spotify_id, name, tracks')
        .neq('owner_spotify_id', mySpotifyId);

    final playlistsByOwner = <String, List<SamplePlaylist>>{};
    for (final row in playlistRows) {
      final owner = (row['owner_spotify_id'] ?? '').toString();
      final name = (row['name'] ?? '').toString();
      final rawTracks = (row['tracks'] as List<dynamic>? ?? []);
      final tracks = rawTracks
          .whereType<Map<String, dynamic>>()
          .map(
            (t) => SampleTrack(
              (t['title'] ?? '').toString(),
              (t['artist'] ?? '').toString(),
            ),
          )
          .where((t) => t.title.isNotEmpty)
          .toList();

      playlistsByOwner.putIfAbsent(owner, () => []).add(
            SamplePlaylist(name, tracks),
          );
    }

    return usersRows.map<SampleUser>((row) {
      final id = (row['spotify_id'] ?? '').toString();
      final name = (row['display_name'] ?? '이름 없음').toString();
      final artists = (row['top_artists'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList();

      return SampleUser(
        id: id,
        name: name,
        artists: artists,
        playlists: playlistsByOwner[id] ?? const [],
        isSample: false,
      );
    }).toList();
  }

  Future<void> ensureChatRoom(String mySpotifyId, String otherSpotifyId) async {
    await ensureSignedIn();
    final pair = [mySpotifyId.trim(), otherSpotifyId.trim()]..sort();
    await _client.from('chat_rooms').upsert({
      'room_id': '${pair[0]}_${pair[1]}',
      'participant_a': pair[0],
      'participant_b': pair[1],
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  Stream<List<RealtimeMessage>> watchMessages(String roomId) {
    return _client
        .from('messages')
        .stream(primaryKey: ['id'])
        .eq('room_id', roomId)
        .order('created_at', ascending: true)
        .map(
          (rows) => rows
              .map(
                (r) => RealtimeMessage(
                  id: (r['id'] as num).toInt(),
                  senderId: (r['sender_id'] ?? '').toString(),
                  text: (r['text'] ?? '').toString(),
                  createdAt: DateTime.tryParse(
                        (r['created_at'] ?? '').toString(),
                      ) ??
                      DateTime.now(),
                ),
              )
              .toList(),
        );
  }

  Future<void> sendMessage({
    required String roomId,
    required String senderId,
    required String text,
  }) async {
    await ensureSignedIn();
    final now = DateTime.now().toUtc().toIso8601String();
    await _client.from('messages').insert({
      'room_id': roomId,
      'sender_id': senderId,
      'text': text,
    });
    await _client.from('chat_rooms').update({
      'last_message': text,
      'updated_at': now,
    }).eq('room_id', roomId);
  }
}
