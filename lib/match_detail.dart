import 'package:flutter/material.dart';
import 'playlist_detail.dart';
import 'playlist_store.dart';
import 'supabase_repository.dart';

import 'chat_screen.dart';
import 'matching.dart';

class MatchDetailScreen extends StatelessWidget {
  final MatchResult match;
  final PlaylistStore? store;
  final String? mySpotifyId;
  final SupabaseRepository? repository;

  const MatchDetailScreen({
    super.key,
    required this.match,
    this.store,
    this.mySpotifyId,
    this.repository,
  });

  @override
  Widget build(BuildContext context) {
    final activeStore = store ?? PlaylistStore.instance;
    final isSample = match.user.isSample;

    return Scaffold(
      appBar: AppBar(title: Text(match.user.name)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            isSample
                ? '예시 사용자입니다. 실제 사용자가 아니며 유사도만 내 아티스트로 계산한 값입니다.'
                : '실제 Spotify 사용자입니다. 내 Top 아티스트와 유사도를 계산했습니다.',
            style: TextStyle(
              color: isSample ? Colors.amber : const Color(0xFF1DB954),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '취향 유사도 ${(match.score * 100).round()}%',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          _title('공통 아티스트'),
          Text(match.common.isEmpty ? '공통 아티스트가 없어요.' : match.common.join(', ')),
          _title('이 사용자가 자주 듣는 아티스트'),
          Text(match.user.artists.join(', ')),
          _title(
            isSample ? '이 사용자의 플레이리스트 (예시)' : '이 사용자의 플레이리스트',
          ),
          if (match.user.playlists.isEmpty)
            const Text(
              '공유된 플레이리스트가 없어요.',
              style: TextStyle(color: Colors.grey),
            )
          else
            ListenableBuilder(
              listenable: activeStore,
              builder: (context, _) {
                return Column(
                  children: match.user.playlists.map((p) {
                    final savedCount = activeStore.savedCountInPlaylist(
                      match.user.name,
                      p.name,
                    );
                    return ListTile(
                      leading: const Icon(Icons.queue_music),
                      title: Text(p.name),
                      subtitle: Text(
                        savedCount > 0
                            ? '${p.tracks.length}곡 · $savedCount곡 저장됨'
                            : '${p.tracks.length}곡',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (savedCount > 0)
                            const Padding(
                              padding: EdgeInsets.only(right: 4),
                              child: Icon(
                                Icons.check_circle,
                                color: Color(0xFF1DB954),
                                size: 18,
                              ),
                            ),
                          const Icon(Icons.chevron_right),
                        ],
                      ),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PlaylistDetailScreen(
                            playlist: p,
                            ownerName: match.user.name,
                            commonArtists: match.common,
                            store: activeStore,
                            isSample: isSample,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ChatScreen(
                  match: match,
                  mySpotifyId: mySpotifyId,
                  repository: repository,
                ),
              ),
            ),
            icon: const Icon(Icons.chat_bubble_outline),
            label: Text(isSample ? '대화 시작 (예시)' : '대화 시작'),
          ),
        ),
      ),
    );
  }

  Widget _title(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 8),
      child: Text(
        text,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
    );
  }
}