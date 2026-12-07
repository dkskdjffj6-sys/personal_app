import 'dart:async';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import 'itunes_preview_service.dart';
import 'matching.dart';

// [🎯 Effective Dart] 적용: abstract interface class, /// 문서 주석, const 생성자, 타입 추론

/// 30초 미리듣기 오디오 재생을 위한 추상 플레이어 인터페이스.
abstract interface class PreviewAudioPlayer {
  /// 현재 재생 위치 스트림.
  Stream<Duration> get positionStream;

  /// 재생 완료 여부 스트림.
  Stream<bool> get completedStream;

  /// [url]의 오디오 소스를 로드합니다.
  Future<void> setUrl(String url);

  /// 오디오 재생을 시작하거나 재개합니다.
  Future<void> play();

  /// 오디오 재생을 일시정지합니다.
  Future<void> pause();

  /// 오디오 재생을 중지합니다.
  Future<void> stop();

  /// 재생 위치를 [position]으로 이동합니다.
  Future<void> seek(Duration position);

  /// 플레이어 리소스를 해제합니다.
  Future<void> dispose();
}

/// `just_audio`의 [AudioPlayer]를 감싸는 기본 구현체.
class JustAudioPreviewPlayer implements PreviewAudioPlayer {
  final AudioPlayer _player = AudioPlayer();

  @override
  Stream<Duration> get positionStream => _player.positionStream;

  @override
  Stream<bool> get completedStream => _player.playerStateStream.map(
    (state) => state.processingState == ProcessingState.completed,
  );

  @override
  Future<void> setUrl(String url) => _player.setUrl(url);

  @override
  Future<void> play() => _player.play();

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> stop() => _player.stop();

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> dispose() => _player.dispose();
}

/// 30초 미리듣기 상태와 실제 오디오 재생을 관리하는 컨트롤러.
class TrackPreviewController extends ChangeNotifier {
  /// 미리듣기 최대 길이(초).
  static const int previewDurationSeconds = 30;

  final ItunesPreviewService _previewService;
  final PreviewAudioPlayer Function() _playerFactory;

  PreviewAudioPlayer? _player;
  StreamSubscription<Duration>? _positionSubscription;
  StreamSubscription<bool>? _completedSubscription;

  SampleTrack? _currentTrack;
  bool _isPlaying = false;
  bool _isLoading = false;
  int _elapsedSeconds = 0;
  String? _errorMessage;
  int _requestId = 0;
  bool _disposed = false;

  /// [TrackPreviewController] 인스턴스를 생성합니다.
  TrackPreviewController({
    ItunesPreviewService? previewService,
    PreviewAudioPlayer Function()? playerFactory,
  }) : _previewService = previewService ?? ItunesPreviewService(),
       _playerFactory = playerFactory ?? JustAudioPreviewPlayer.new;

  /// 현재 선택된 트랙.
  SampleTrack? get currentTrack => _currentTrack;

  /// 현재 오디오 재생 여부.
  bool get isPlaying => _isPlaying;

  /// 음원 URL 조회 또는 버퍼링 중 여부.
  bool get isLoading => _isLoading;

  /// 현재 경과 시간(초).
  int get elapsedSeconds => _elapsedSeconds;

  /// 미리듣기 진행률 (`0.0` ~ `1.0`).
  double get progress =>
      (_elapsedSeconds / previewDurationSeconds).clamp(0.0, 1.0);

  /// 재생 실패 또는 음원 미발견 시 안내 메시지.
  String? get errorMessage => _errorMessage;

  /// [track]이 현재 선택된 트랙인지 여부를 반환합니다.
  bool isTrackCurrent(SampleTrack track) =>
      _currentTrack != null &&
      _currentTrack!.title == track.title &&
      _currentTrack!.artist == track.artist;

  /// [track]이 현재 재생 중인지 여부를 반환합니다.
  bool isTrackPlaying(SampleTrack track) => _isPlaying && isTrackCurrent(track);

  /// [track]의 미리듣기를 재생하거나 일시정지/재개합니다.
  Future<void> toggleTrack(SampleTrack track) async {
    if (isTrackCurrent(track)) {
      if (_isLoading) return;
      if (_errorMessage != null) {
        await _loadAndPlay(track);
        return;
      }
      if (_isPlaying) {
        await pause();
      } else {
        await resume();
      }
      return;
    }

    await _loadAndPlay(track);
  }

  Future<void> _loadAndPlay(SampleTrack track) async {
    final requestId = ++_requestId;
    await _player?.stop();

    _currentTrack = track;
    _isPlaying = false;
    _isLoading = true;
    _elapsedSeconds = 0;
    _errorMessage = null;
    notifyListeners();

    try {
      final previewUrl = await _previewService.fetchPreviewUrl(
        title: track.title,
        artist: track.artist,
      );
      if (_disposed || requestId != _requestId) return;

      if (previewUrl == null || previewUrl.isEmpty) {
        _isLoading = false;
        _isPlaying = false;
        _errorMessage = '미리듣기 음원을 찾지 못했어요.';
        notifyListeners();
        return;
      }

      final player = _ensurePlayer();
      await player.setUrl(previewUrl);
      if (_disposed || requestId != _requestId) return;

      _isLoading = false;
      _isPlaying = true;
      notifyListeners();

      await player.play();
    } catch (_) {
      if (_disposed || requestId != _requestId) return;
      _isLoading = false;
      _isPlaying = false;
      _errorMessage = '음원 재생에 실패했어요. 네트워크를 확인해 주세요.';
      notifyListeners();
    }
  }

  /// 현재 재생 중인 미리듣기를 일시정지합니다.
  Future<void> pause() async {
    if (!_isPlaying) return;
    _isPlaying = false;
    notifyListeners();
    await _player?.pause();
  }

  /// 일시정지된 미리듣기를 재개합니다.
  Future<void> resume() async {
    if (_currentTrack == null || _isPlaying || _isLoading) return;
    final player = _ensurePlayer();
    if (_elapsedSeconds >= previewDurationSeconds) {
      _elapsedSeconds = 0;
      await player.seek(Duration.zero);
    }
    _isPlaying = true;
    notifyListeners();
    await player.play();
  }

  /// 미리듣기를 정지하고 하단 바를 닫습니다.
  Future<void> stop() async {
    _requestId++;
    _currentTrack = null;
    _isPlaying = false;
    _isLoading = false;
    _elapsedSeconds = 0;
    _errorMessage = null;
    notifyListeners();
    await _player?.stop();
  }

  PreviewAudioPlayer _ensurePlayer() {
    final existing = _player;
    if (existing != null) return existing;

    final created = _playerFactory();
    _player = created;

    _positionSubscription = created.positionStream.listen((position) {
      if (_disposed || _currentTrack == null || _isLoading) return;
      final seconds = position.inSeconds.clamp(0, previewDurationSeconds);
      if (seconds >= previewDurationSeconds && _isPlaying) {
        _elapsedSeconds = previewDurationSeconds;
        _isPlaying = false;
        notifyListeners();
        unawaited(created.pause());
        return;
      }
      if (seconds != _elapsedSeconds) {
        _elapsedSeconds = seconds;
        notifyListeners();
      }
    });

    _completedSubscription = created.completedStream.listen((completed) {
      if (_disposed || !completed || _currentTrack == null) return;
      if (_isPlaying || _elapsedSeconds < previewDurationSeconds) {
        _isPlaying = false;
        _elapsedSeconds = previewDurationSeconds;
        notifyListeners();
      }
    });

    return created;
  }

  @override
  void dispose() {
    _disposed = true;
    _requestId++;
    unawaited(_positionSubscription?.cancel());
    unawaited(_completedSubscription?.cancel());
    unawaited(_player?.dispose());
    super.dispose();
  }
}

/// 화면 하단 또는 섹션 내에 표시하는 30초 미리듣기 바.
class TrackPreviewBar extends StatelessWidget {
  /// 미리듣기 상태를 제공하는 컨트롤러.
  final TrackPreviewController controller;

  /// [TrackPreviewBar] 위젯을 생성합니다.
  const TrackPreviewBar({super.key, required this.controller});

  String _formatSeconds(int sec) {
    final s = sec.toString().padLeft(2, '0');
    return '0:$s';
  }

  String _buildSubtitle() {
    if (controller.isLoading) {
      return 'iTunes에서 미리듣기 음원 불러오는 중...';
    }
    if (controller.errorMessage != null) {
      return controller.errorMessage!;
    }
    return '30초 미리듣기 (iTunes) · '
        '${_formatSeconds(controller.elapsedSeconds)} / '
        '0:${TrackPreviewController.previewDurationSeconds}';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final track = controller.currentTrack;
        if (track == null) return const SizedBox.shrink();

        final hasError = controller.errorMessage != null;

        return Card(
          margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    if (controller.isLoading)
                      const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Color(0xFF1DB954),
                        ),
                      )
                    else
                      Icon(
                        hasError
                            ? Icons.error_outline
                            : controller.isPlaying
                            ? Icons.graphic_eq
                            : Icons.music_note,
                        color: hasError
                            ? Colors.orangeAccent
                            : const Color(0xFF1DB954),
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
                            _buildSubtitle(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              color: hasError
                                  ? Colors.orangeAccent
                                  : Colors.grey,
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
                      onPressed: controller.isLoading
                          ? null
                          : () => controller.toggleTrack(track),
                    ),
                    IconButton(
                      tooltip: '미리듣기 닫기',
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: controller.stop,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                LinearProgressIndicator(
                  value: controller.isLoading ? null : controller.progress,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
