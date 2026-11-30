import 'package:flutter/material.dart';
import 'playlist_detail.dart';

import 'chat_screen.dart';
import 'matching.dart';

class MatchDetailScreen extends StatelessWidget {
  final MatchResult match;

  const MatchDetailScreen({super.key, required this.match});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(match.user.name)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            '예시 사용자입니다. 실제 사용자가 아니며 유사도만 내 아티스트로 계산한 값입니다.',
            style: TextStyle(color: Colors.amber),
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
          _title('이 사용자의 플레이리스트 (예시)'),
          ...match.user.playlists.map(
            (p) => ListTile(
              leading: const Icon(Icons.queue_music),
              title: Text(p.name),
              subtitle: Text('${p.tracks.length}곡'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => PlaylistDetailScreen(
                    playlist: p,
                    ownerName: match.user.name,
                    commonArtists: match.common,
                    match: match,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => ChatScreen(match: match)),
            ),
            icon: const Icon(Icons.chat_bubble_outline),
            label: const Text('대화 시작 (예시)'),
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