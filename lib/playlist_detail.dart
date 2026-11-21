import 'package:flutter/material.dart';

import 'matching.dart';

class PlaylistDetailScreen extends StatelessWidget {
  final SamplePlaylist playlist;
  final String ownerName;
  final List<String> commonArtists;

  const PlaylistDetailScreen({
    super.key,
    required this.playlist,
    required this.ownerName,
    required this.commonArtists,
  });

  bool _isCommon(String artist) {
    final a = artist.trim().toLowerCase();
    return commonArtists.any((c) => c.trim().toLowerCase() == a);
  }

  @override
  Widget build(BuildContext context) {
    final commonCount =
        playlist.tracks.where((t) => _isCommon(t.artist)).length;

    return Scaffold(
      appBar: AppBar(title: Text(playlist.name)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            '예시 데이터입니다. 실제 사용자의 플레이리스트가 아니며 곡 제목도 가짜입니다.',
            style: TextStyle(color: Colors.amber),
          ),
          const SizedBox(height: 16),
          Text(
            playlist.name,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            '$ownerName · ${playlist.tracks.length}곡 중 '
            '내 아티스트와 겹치는 곡 $commonCount곡',
            style: const TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 12),
          if (playlist.tracks.isEmpty)
            const Text('곡이 없어요.')
          else
            ...List.generate(playlist.tracks.length, (i) {
              final t = playlist.tracks[i];
              final common = _isCommon(t.artist);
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
                title: Text(t.title),
                subtitle: Text(t.artist),
                trailing: common
                    ? const Chip(
                        label: Text('공통', style: TextStyle(fontSize: 12)),
                        visualDensity: VisualDensity.compact,
                      )
                    : null,
              );
            }),
        ],
      ),
    );
  }
}