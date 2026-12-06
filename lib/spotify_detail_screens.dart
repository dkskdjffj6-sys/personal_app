import 'package:flutter/material.dart';

import 'matching.dart';
import 'playlist_store.dart';
import 'spotify_service.dart';
import 'track_preview_bar.dart';

/// 내 Spotify 플레이리스트(예: 팝, JPOP)를 눌렀을 때 실제 수록곡과 앱 내 추가 곡을 보여 주는 화면.
class MyPlaylistDetailScreen extends StatefulWidget {
  final String playlistId;
  final String playlistName;
  final int? totalTracks;
  final SpotifyService spotify;
  final PlaylistStore store;

  const MyPlaylistDetailScreen({
    super.key,
    required this.playlistId,
    required this.playlistName,
    this.totalTracks,
    required this.spotify,
    required this.store,
  });

  @override
  State<MyPlaylistDetailScreen> createState() => _MyPlaylistDetailScreenState();
}

class _MyPlaylistDetailScreenState extends State<MyPlaylistDetailScreen> {
  final TrackPreviewController _preview = TrackPreviewController();
  late final Future<List<Map<String, String>>> _tracksFuture;

  @override
  void initState() {
    super.initState();
    _tracksFuture = widget.spotify.getPlaylistTracks(widget.playlistId);
  }

  @override
  void dispose() {
    _preview.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final folderId = 'spotify:${widget.playlistId}';

    return ListenableBuilder(
      listenable: Listenable.merge([widget.store, _preview]),
      builder: (context, _) {
        final addedTracks = widget.store.folders
            .where((f) => f.id == folderId)
            .expand((f) => f.tracks)
            .toList();

        return Scaffold(
          appBar: AppBar(title: Text(widget.playlistName)),
          body: FutureBuilder<List<Map<String, String>>>(
            future: _tracksFuture,
            builder: (context, snap) {
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    widget.playlistName,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (widget.totalTracks != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Spotify 플레이리스트 · ${widget.totalTracks}곡',
                      style: const TextStyle(color: Colors.grey),
                    ),
                  ],
                  if (addedTracks.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    const Text(
                      '앱에서 추가한 곡',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    ...addedTracks.map((s) {
                      final isPlaying = _preview.isTrackPlaying(s.track);
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(
                          Icons.bookmark_added,
                          color: Color(0xFF1DB954),
                        ),
                        title: Text(s.track.title),
                        subtitle: Text(
                          '${s.track.artist} · ${s.ownerName} (${s.playlistName})',
                        ),
                        trailing: IconButton(
                          tooltip: isPlaying ? '일시정지' : '예시 곡 듣기',
                          icon: Icon(
                            isPlaying
                                ? Icons.pause_circle_filled
                                : Icons.play_circle_outline,
                            color: isPlaying ? const Color(0xFF1DB954) : null,
                          ),
                          onPressed: () => _preview.toggleTrack(s.track),
                        ),
                      );
                    }),
                  ],
                  const SizedBox(height: 20),
                  const Text(
                    'Spotify 수록곡',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  if (snap.connectionState == ConnectionState.waiting)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (snap.hasError)
                    Text(
                      '수록곡을 불러오지 못했어요: ${snap.error}',
                      style: const TextStyle(color: Colors.redAccent),
                    )
                  else if (snap.data == null || snap.data!.isEmpty)
                    const Text(
                      '표시할 곡이 없어요.',
                      style: TextStyle(color: Colors.grey),
                    )
                  else
                    ...List.generate(snap.data!.length, (i) {
                      final raw = snap.data![i];
                      final track = SampleTrack(
                        raw['title'] ?? '',
                        raw['artist'] ?? '',
                      );
                      final isPlaying = _preview.isTrackPlaying(track);
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: SizedBox(
                          width: 28,
                          child: Text(
                            '${i + 1}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.grey),
                          ),
                        ),
                        title: Text(track.title),
                        subtitle: Text(track.artist),
                        trailing: IconButton(
                          tooltip: isPlaying ? '일시정지' : '예시 곡 듣기',
                          icon: Icon(
                            isPlaying
                                ? Icons.pause_circle_filled
                                : Icons.play_circle_outline,
                            color: isPlaying ? const Color(0xFF1DB954) : null,
                          ),
                          onPressed: () => _preview.toggleTrack(track),
                        ),
                      );
                    }),
                ],
              );
            },
          ),
          bottomNavigationBar: SafeArea(
            child: TrackPreviewBar(controller: _preview),
          ),
        );
      },
    );
  }
}

/// 자주 듣는 아티스트를 눌렀을 때 대표곡 목록을 보여 주는 화면.
class ArtistTopTracksScreen extends StatefulWidget {
  final String artistId;
  final String artistName;
  final String? imageUrl;
  final List<String> genres;
  final SpotifyService spotify;

  const ArtistTopTracksScreen({
    super.key,
    required this.artistId,
    required this.artistName,
    this.imageUrl,
    this.genres = const [],
    required this.spotify,
  });

  @override
  State<ArtistTopTracksScreen> createState() => _ArtistTopTracksScreenState();
}

class _ArtistTopTracksScreenState extends State<ArtistTopTracksScreen> {
  final TrackPreviewController _preview = TrackPreviewController();
  late final Future<List<Map<String, String>>> _topTracksFuture;

  @override
  void initState() {
    super.initState();
    _topTracksFuture = widget.spotify.getArtistTopTracks(
      widget.artistId,
      artistName: widget.artistName,
    );
  }

  @override
  void dispose() {
    _preview.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _preview,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(title: Text(widget.artistName)),
          body: FutureBuilder<List<Map<String, String>>>(
            future: _topTracksFuture,
            builder: (context, snap) {
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: widget.imageUrl != null
                            ? Image.network(
                                widget.imageUrl!,
                                width: 72,
                                height: 72,
                                fit: BoxFit.cover,
                              )
                            : Container(
                                width: 72,
                                height: 72,
                                color: Colors.grey.shade800,
                                child: const Icon(Icons.person),
                              ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.artistName,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (widget.genres.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                widget.genres.take(3).join(' · '),
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    '대표곡',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  if (snap.connectionState == ConnectionState.waiting)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (snap.hasError)
                    Text(
                      '대표곡을 불러오지 못했어요: ${snap.error}',
                      style: const TextStyle(color: Colors.redAccent),
                    )
                  else if (snap.data == null || snap.data!.isEmpty)
                    const Text(
                      '표시할 대표곡이 없어요.',
                      style: TextStyle(color: Colors.grey),
                    )
                  else
                    ...List.generate(snap.data!.length, (i) {
                      final raw = snap.data![i];
                      final track = SampleTrack(
                        raw['title'] ?? '',
                        raw['artist'] ?? widget.artistName,
                      );
                      final album = raw['album'] ?? '';
                      final isPlaying = _preview.isTrackPlaying(track);
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: SizedBox(
                          width: 28,
                          child: Text(
                            '${i + 1}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.grey),
                          ),
                        ),
                        title: Text(track.title),
                        subtitle: Text(
                          album.isNotEmpty
                              ? '${track.artist} · $album'
                              : track.artist,
                        ),
                        trailing: IconButton(
                          tooltip: isPlaying ? '일시정지' : '예시 곡 듣기',
                          icon: Icon(
                            isPlaying
                                ? Icons.pause_circle_filled
                                : Icons.play_circle_outline,
                            color: isPlaying ? const Color(0xFF1DB954) : null,
                          ),
                          onPressed: () => _preview.toggleTrack(track),
                        ),
                      );
                    }),
                ],
              );
            },
          ),
          bottomNavigationBar: SafeArea(
            child: TrackPreviewBar(controller: _preview),
          ),
        );
      },
    );
  }
}
