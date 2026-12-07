import 'package:flutter/material.dart';

import 'spotify_service.dart';
import 'match_detail.dart';
import 'matching.dart';
import 'playlist_store.dart';
import 'spotify_detail_screens.dart';
import 'supabase_config.dart';
import 'supabase_repository.dart';
import 'track_preview_bar.dart';

// [🎯 Effective Dart] 적용: 비동기 초기화 순서 보장
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseConfig.initializeIfConfigured();
  await PlaylistStore.instance.load();
  runApp(const PersonalApp());
}

class PersonalApp extends StatelessWidget {
  const PersonalApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SpotiChat',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        colorSchemeSeed: const Color(0xFF1DB954),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  final SpotifyService? spotifyService;
  final PlaylistStore? playlistStore;
  final SupabaseRepository? supabaseRepository;

  const HomeScreen({
    super.key,
    this.spotifyService,
    this.playlistStore,
    this.supabaseRepository,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final SpotifyService _spotify =
      widget.spotifyService ?? SpotifyService();
  late final PlaylistStore _store =
      widget.playlistStore ?? PlaylistStore.instance;
  late final SupabaseRepository? _supabaseRepo =
      widget.supabaseRepository ??
      (SupabaseConfig.isConfigured ? SupabaseRepository() : null);
  final TrackPreviewController _preview = TrackPreviewController();

  bool _loading = false;
  String? _error;
  String? _supabaseNotice;
  Map<String, dynamic>? _me;
  List<dynamic> _playlists = [];
  List<dynamic> _artists = [];
  List<SampleUser> _realUsers = [];

  @override
  void dispose() {
    _preview.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    setState(() {
      _loading = true;
      _error = null;
      _supabaseNotice = null;
    });
    try {
      await _spotify.login();
      final me = await _spotify.getMe();
      final playlists = await _spotify.getPlaylists();
      final artists = await _spotify.getTopArtists();
      var realUsers = <SampleUser>[];
      String? notice;

      if (_supabaseRepo != null) {
        try {
          realUsers = await _syncWithSupabase(me, playlists, artists);
        } catch (e) {
          notice = 'Supabase 연동 실패 (예시 사용자만 표시): $e';
        }
      }

      if (!mounted) return;
      _store.setMySpotifyPlaylists(playlists);
      setState(() {
        _me = me;
        _playlists = playlists;
        _artists = artists;
        _realUsers = realUsers;
        _supabaseNotice = notice;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = '로그인 또는 데이터 불러오기에 실패했어요: $e');
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<List<SampleUser>> _syncWithSupabase(
    Map<String, dynamic> me,
    List<dynamic> playlists,
    List<dynamic> artists,
  ) async {
    final repo = _supabaseRepo!;
    final myId = (me['id'] ?? '').toString();
    final displayName = (me['display_name'] ?? '이름 없음').toString();
    final avatarUrl = _imageUrl(me);
    final topArtistNames = artists
        .map((a) => (a['name'] ?? '').toString())
        .where((name) => name.isNotEmpty)
        .toList();

    final syncedPlaylists = <SamplePlaylist>[];
    for (final item in playlists.take(5)) {
      if (item is! Map<String, dynamic>) continue;
      final playlistId = (item['id'] ?? '').toString();
      final playlistName = (item['name'] ?? '').toString();
      if (playlistId.isEmpty || playlistName.isEmpty) continue;
      try {
        final rawTracks = await _spotify.getPlaylistTracks(playlistId);
        final tracks = rawTracks
            .map((t) => SampleTrack(t['title'] ?? '', t['artist'] ?? ''))
            .toList();
        syncedPlaylists.add(SamplePlaylist(playlistName, tracks));
      } catch (_) {
        syncedPlaylists.add(SamplePlaylist(playlistName, const []));
      }
    }

    await repo.syncMyProfile(
      spotifyId: myId,
      displayName: displayName,
      avatarUrl: avatarUrl,
      topArtists: topArtistNames,
      playlists: syncedPlaylists,
    );
    return repo.fetchOtherUsers(myId);
  }

  void _logout() {
    _spotify.logout();
    _store.clear();
    _preview.stop();
    setState(() {
      _me = null;
      _playlists = [];
      _artists = [];
      _realUsers = [];
      _error = null;
      _supabaseNotice = null;
    });
  }

  String? _imageUrl(dynamic item) {
    final images = item['images'] as List<dynamic>?;
    if (images == null || images.isEmpty) return null;
    return images.first['url'] as String?;
  }

  @override
  Widget build(BuildContext context) {
    final loggedIn = _me != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('🎧 SpotiChat'),
        actions: [
          if (loggedIn)
            TextButton(onPressed: _logout, child: const Text('로그아웃')),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : loggedIn
          ? _buildContent()
          : _buildLogin(),
    );
  }

  Widget _buildLogin() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              '취향이 비슷한 사람과 플레이리스트로 이야기해요',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18),
            ),
            const SizedBox(height: 8),
            const Text(
              'Spotify로 로그인하면 내 플레이리스트와 자주 듣는 아티스트를 불러와요.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton(onPressed: _login, child: const Text('Spotify로 로그인')),
            if (_error != null) ...[
              const SizedBox(height: 16),
              Text(_error!, style: const TextStyle(color: Colors.redAccent)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (_playlists.isNotEmpty && !_store.hasSpotifyPlaylists) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_store.hasSpotifyPlaylists) {
          _store.setMySpotifyPlaylists(_playlists);
        }
      });
    }
    final profileImage = _imageUrl(_me);
    final myNames = _artists.map((a) => (a['name'] ?? '').toString()).toList();
    final candidates = <SampleUser>[
      ..._realUsers,
      if (_realUsers.length < 3) ...sampleUsers,
    ];
    final matches = computeMatches(myNames, candidates: candidates);
    final mySpotifyId = _me?['id']?.toString();
    final matchSectionTitle = _realUsers.isEmpty
        ? '취향이 비슷한 사람 (예시 사용자 · 실제 사용자 아님)'
        : _realUsers.length < 3
        ? '취향이 비슷한 사람 (실제 사용자 우선 · 예시 포함)'
        : '취향이 비슷한 사람';

    return ListenableBuilder(
      listenable: _store,
      builder: (context, _) {
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundImage: profileImage != null
                      ? NetworkImage(profileImage)
                      : null,
                  child: profileImage == null ? const Icon(Icons.person) : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '${_me!['display_name'] ?? '이름 없음'} 님, 안녕하세요',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            if (_supabaseNotice != null) ...[
              const SizedBox(height: 12),
              Text(
                _supabaseNotice!,
                style: const TextStyle(color: Colors.amber, fontSize: 12),
              ),
            ],
            _sectionTitle('내 플레이리스트'),
            _horizontalList(_playlists, '플레이리스트가 없어요.', isPlaylist: true),
            _sectionTitle('내가 저장한 플레이리스트'),
            _buildSavedPlaylistsSection(),
            _sectionTitle('내가 자주 듣는 아티스트'),
            _horizontalList(_artists, '아직 충분히 들은 기록이 없어요.'),
            _sectionTitle(matchSectionTitle),
            ...matches.map(
              (m) => Card(
                child: ListTile(
                  title: Row(
                    children: [
                      Flexible(child: Text(m.user.name)),
                      if (!m.user.isSample) ...[
                        const SizedBox(width: 8),
                        const Chip(
                          label: Text('실제', style: TextStyle(fontSize: 11)),
                          visualDensity: VisualDensity.compact,
                        ),
                      ],
                    ],
                  ),
                  subtitle: Text(
                    m.common.isEmpty
                        ? '공통 아티스트 없음'
                        : '공통 아티스트 ${m.common.length}명: ${m.common.join(', ')}',
                  ),
                  trailing: Text(
                    '${(m.score * 100).round()}%',
                    style: const TextStyle(
                      color: Color(0xFF1DB954),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => MatchDetailScreen(
                        match: m,
                        store: _store,
                        mySpotifyId: mySpotifyId,
                        repository: _supabaseRepo,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSavedPlaylistsSection() {
    final folders = _store.nonEmptyFolders;
    if (folders.isEmpty) {
      return const Text(
        '아직 저장한 곡이 없어요. 취향이 비슷한 사람의 플레이리스트에서 원하는 곡을 골라 내 플레이리스트나 새 폴더에 저장해 보세요.',
        style: TextStyle(color: Colors.grey),
      );
    }

    return ListenableBuilder(
      listenable: _preview,
      builder: (context, _) {
        return Column(
          children: [
            ...folders.map((folder) {
              return Card(
                child: ExpansionTile(
                  initiallyExpanded: true,
                  leading: Icon(
                    folder.isSpotifyPlaylist
                        ? Icons.queue_music
                        : Icons.folder_special,
                    color: const Color(0xFF1DB954),
                  ),
                  title: Text(folder.name),
                  subtitle: Text(
                    '${folder.isSpotifyPlaylist ? '내 Spotify 플레이리스트에 추가됨' : '새 폴더'} · ${folder.tracks.length}곡',
                  ),
                  children: folder.tracks.map((s) {
                    final isPlaying = _preview.isTrackPlaying(s.track);
                    return ListTile(
                      title: Text(s.track.title),
                      subtitle: Text(
                        '${s.track.artist} · ${s.ownerName} (${s.playlistName})',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: isPlaying ? '일시정지' : '예시 곡 듣기',
                            icon: Icon(
                              isPlaying
                                  ? Icons.pause_circle_filled
                                  : Icons.play_circle_outline,
                              color: isPlaying ? const Color(0xFF1DB954) : null,
                            ),
                            onPressed: () => _preview.toggleTrack(s.track),
                          ),
                          IconButton(
                            tooltip: '저장 삭제',
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () {
                              if (_preview.isTrackCurrent(s.track)) {
                                _preview.stop();
                              }
                              _store.removeTrackFromFolder(folder.id, s.id);
                              ScaffoldMessenger.of(context)
                                ..hideCurrentSnackBar()
                                ..showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      "'${s.track.title}' 저장을 취소했어요.",
                                    ),
                                  ),
                                );
                            },
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              );
            }),
            TrackPreviewBar(controller: _preview),
          ],
        );
      },
    );
  }

  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 8),
      child: Text(
        text,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _horizontalList(
    List<dynamic> items,
    String emptyMessage, {
    bool isPlaylist = false,
  }) {
    if (items.isEmpty) return Text(emptyMessage);
    return SizedBox(
      height: 190,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final item = items[index];
          final url = _imageUrl(item);
          String meta = '';
          int? totalCount;
          if (isPlaylist) {
            final total = (item['items']?['total'] ?? item['tracks']?['total']);
            totalCount = total is int ? total : int.tryParse('${total ?? ''}');
            if (totalCount != null) meta = '$totalCount곡';
          } else {
            final genres = item['genres'] as List<dynamic>?;
            if (genres != null && genres.isNotEmpty) meta = '${genres.first}';
          }

          final card = SizedBox(
            width: 130,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: url != null
                      ? Image.network(
                          url,
                          width: 130,
                          height: 130,
                          fit: BoxFit.cover,
                        )
                      : Container(
                          width: 130,
                          height: 130,
                          color: Colors.grey.shade800,
                          child: const Icon(Icons.music_note),
                        ),
                ),
                const SizedBox(height: 6),
                Text(
                  item['name'] ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                if (meta.isNotEmpty)
                  Text(
                    meta,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
              ],
            ),
          );

          final itemId = (item is Map ? item['id'] : null)?.toString() ?? '';
          if (itemId.isEmpty) return card;

          return InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () {
              final name = (item['name'] ?? '').toString();
              if (isPlaylist) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => MyPlaylistDetailScreen(
                      playlistId: itemId,
                      playlistName: name,
                      totalTracks: totalCount,
                      spotify: _spotify,
                      store: _store,
                    ),
                  ),
                );
              } else {
                final genres = (item['genres'] as List<dynamic>? ?? [])
                    .map((g) => g.toString())
                    .toList();
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ArtistTopTracksScreen(
                      artistId: itemId,
                      artistName: name,
                      imageUrl: url,
                      genres: genres,
                      spotify: _spotify,
                    ),
                  ),
                );
              }
            },
            child: card,
          );
        },
      ),
    );
  }
}
