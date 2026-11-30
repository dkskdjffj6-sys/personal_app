// [🎯 Effective Dart] 적용: const 생성자, /// 문서 주석, 컴포넌트 위젯 분리, 불변 데이터 전달, 타입 추론
import 'package:flutter/material.dart';

import 'chat_screen.dart';
import 'matching.dart';

/// 다른 사용자(또는 매칭 상대)의 플레이리스트 상세 화면.
///
/// 플레이리스트 수록곡 목록, 내 취향과의 공통 아티스트 통계 및
/// 특정 트랙을 주제로 상대방과 바로 대화를 시작할 수 있는 액션을 제공합니다.
class PlaylistDetailScreen extends StatelessWidget {
  final SamplePlaylist playlist;
  final String ownerName;
  final List<String> commonArtists;
  final MatchResult? match;

  const PlaylistDetailScreen({
    super.key,
    required this.playlist,
    required this.ownerName,
    required this.commonArtists,
    this.match,
  });

  bool _isCommon(String artist) {
    final target = artist.trim().toLowerCase();
    return commonArtists.any((c) => c.trim().toLowerCase() == target);
  }

  void _startChatWithTrack(BuildContext context, SampleTrack track) {
    final currentMatch = match;
    if (currentMatch == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('\'${track.title}\'을(를) 주제로 대화할 상대 정보가 없습니다.')),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatScreen(match: currentMatch),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final commonCount =
        playlist.tracks.where((t) => _isCommon(t.artist)).length;

    return Scaffold(
      appBar: AppBar(
        title: Text(playlist.name),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 16),
            color: Colors.amber.withAlpha(35),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: const [
                Icon(Icons.info_outline, size: 16, color: Colors.amber),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '예시 플레이리스트입니다. 실제 연동 전 화면 확인용 고정 곡 데이터입니다.',
                    style: TextStyle(color: Colors.amber, fontSize: 11),
                  ),
                ),
              ],
            ),
          ),
          _PlaylistHeaderCard(
            playlistName: playlist.name,
            ownerName: ownerName,
            totalTracks: playlist.tracks.length,
            commonTracksCount: commonCount,
          ),
          const SizedBox(height: 16),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text(
              '수록곡 목록',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
          if (playlist.tracks.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(
                child: Text(
                  '수록된 곡이 없습니다.',
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            )
          else
            ...List.generate(playlist.tracks.length, (index) {
              final track = playlist.tracks[index];
              final isCommon = _isCommon(track.artist);
              return _PlaylistTrackTile(
                index: index + 1,
                track: track,
                isCommon: isCommon,
                onTap: () => _startChatWithTrack(context, track),
              );
            }),
        ],
      ),
    );
  }
}

/// 플레이리스트 상단 요약 정보 카드 위젯.
class _PlaylistHeaderCard extends StatelessWidget {
  final String playlistName;
  final String ownerName;
  final int totalTracks;
  final int commonTracksCount;

  const _PlaylistHeaderCard({
    required this.playlistName,
    required this.ownerName,
    required this.totalTracks,
    required this.commonTracksCount,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      elevation: 0,
      color: theme.colorScheme.surfaceContainerHighest.withAlpha(80),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withAlpha(40),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.queue_music_rounded,
                    color: theme.colorScheme.primary,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        playlistName,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '생성자: $ownerName · 총 $totalTracks곡',
                        style: const TextStyle(color: Colors.grey, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            Row(
              children: [
                Icon(
                  Icons.favorite_rounded,
                  size: 16,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 6),
                Text(
                  '내 취향과 겹치는 아티스트의 곡: $commonTracksCount곡',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// 개별 수록곡 타일 위젯.
class _PlaylistTrackTile extends StatelessWidget {
  final int index;
  final SampleTrack track;
  final bool isCommon;
  final VoidCallback onTap;

  const _PlaylistTrackTile({
    required this.index,
    required this.track,
    required this.isCommon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      elevation: 0,
      color: Colors.transparent,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 4),
        leading: SizedBox(
          width: 28,
          child: Text(
            '$index',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.grey,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        title: Text(
          track.title,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          track.artist,
          style: const TextStyle(color: Colors.grey, fontSize: 12),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isCommon) ...[
              Chip(
                avatar: const Icon(Icons.check, size: 14),
                label: const Text('공통', style: TextStyle(fontSize: 11)),
                backgroundColor: theme.colorScheme.primaryContainer,
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
              ),
              const SizedBox(width: 6),
            ],
            IconButton(
              icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
              tooltip: '이 곡으로 대화하기',
              onPressed: onTap,
            ),
          ],
        ),
        onTap: onTap,
      ),
    );
  }
}
