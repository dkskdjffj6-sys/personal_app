import 'dart:async';

import 'package:flutter/material.dart';

import 'matching.dart';

/// 예시 곡 30초 미리듣기 상태를 관리하는 컨트롤러.
class TrackPreviewController extends ChangeNotifier {
  static const int previewDurationSeconds = 30;

  SampleTrack? _currentTrack;
  bool _isPlaying = false;
  int _elapsedSeconds = 0;
  Timer? _timer;

  SampleTrack? get currentTrack => _currentTrack;
  bool get isPlaying => _isPlaying;
  int get elapsedSeconds => _elapsedSeconds;
  double get progress => _elapsedSeconds / previewDurationSeconds;

  bool isTrackCurrent(SampleTrack track) =>
      _currentTrack != null &&
      _currentTrack!.title == track.title &&
      _currentTrack!.artist == track.artist;

  bool isTrackPlaying(SampleTrack track) => _isPlaying && isTrackCurrent(track);

  void toggleTrack(SampleTrack track) {
    if (isTrackCurrent(track)) {
      if (_isPlaying) {
        pause();
      } else {
        resume();
      }
      return;
    }

    _timer?.cancel();
    _currentTrack = track;
    _elapsedSeconds = 0;
    _isPlaying = true;
    _startTimer();
    notifyListeners();
  }

  void pause() {
    if (!_isPlaying) return;
    _timer?.cancel();
    _isPlaying = false;
    notifyListeners();
  }

  void resume() {
    if (_currentTrack == null || _isPlaying) return;
    if (_elapsedSeconds >= previewDurationSeconds) {
      _elapsedSeconds = 0;
    }
    _isPlaying = true;
    _startTimer();
    notifyListeners();
  }

  void stop() {
    _timer?.cancel();
    _currentTrack = null;
    _isPlaying = false;
    _elapsedSeconds = 0;
    notifyListeners();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_elapsedSeconds + 1 >= previewDurationSeconds) {
        _elapsedSeconds = previewDurationSeconds;
        _isPlaying = false;
        _timer?.cancel();
      } else {
        _elapsedSeconds += 1;
      }
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

/// 화면 하단 또는 섹션 내에 표시하는 예시 곡 미리듣기 바.
class TrackPreviewBar extends StatelessWidget {
  final TrackPreviewController controller;

  const TrackPreviewBar({super.key, required this.controller});

  String _formatSeconds(int sec) {
    final s = sec.toString().padLeft(2, '0');
    return '0:$s';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final track = controller.currentTrack;
        if (track == null) return const SizedBox.shrink();

        return Card(
          margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Icon(
                      controller.isPlaying
                          ? Icons.graphic_eq
                          : Icons.music_note,
                      color: const Color(0xFF1DB954),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${track.title} · ${track.artist}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          Text(
                            '예시 미리듣기 (실제 음원 미포함) · '
                            '${_formatSeconds(controller.elapsedSeconds)} / 0:${TrackPreviewController.previewDurationSeconds}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: controller.isPlaying ? '일시정지' : '재생',
                      icon: Icon(
                        controller.isPlaying
                            ? Icons.pause_circle_filled
                            : Icons.play_circle_filled,
                        color: const Color(0xFF1DB954),
                      ),
                      onPressed: () => controller.toggleTrack(track),
                    ),
                    IconButton(
                      tooltip: '미리듣기 닫기',
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: controller.stop,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                LinearProgressIndicator(value: controller.progress),
              ],
            ),
          ),
        );
      },
    );
  }
}
