import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:personal_app/itunes_preview_service.dart';
import 'package:personal_app/matching.dart';
import 'package:personal_app/track_preview_bar.dart';

// [🎯 Effective Dart] 적용: 타입 추론, const 생성자, 간결한 테스트 헬퍼

class _FakePreviewAudioPlayer implements PreviewAudioPlayer {
  final StreamController<Duration> _positionController =
      StreamController<Duration>.broadcast();
  final StreamController<bool> _completedController =
      StreamController<bool>.broadcast();

  String? lastUrl;
  int playCount = 0;
  int pauseCount = 0;
  int stopCount = 0;
  Duration? lastSeek;
  bool disposed = false;

  @override
  Stream<Duration> get positionStream => _positionController.stream;

  @override
  Stream<bool> get completedStream => _completedController.stream;

  @override
  Future<void> setUrl(String url) async {
    lastUrl = url;
  }

  @override
  Future<void> play() async {
    playCount++;
  }

  @override
  Future<void> pause() async {
    pauseCount++;
  }

  @override
  Future<void> stop() async {
    stopCount++;
  }

  @override
  Future<void> seek(Duration position) async {
    lastSeek = position;
  }

  @override
  Future<void> dispose() async {
    disposed = true;
    await _positionController.close();
    await _completedController.close();
  }

  void emitPosition(Duration position) {
    _positionController.add(position);
  }

  void emitCompleted() {
    _completedController.add(true);
  }
}

void main() {
  group('ItunesPreviewService', () {
    test('곡 제목과 아티스트로 previewUrl을 조회하고 결과를 캐시한다', () async {
      var callCount = 0;
      final client = MockClient((request) async {
        callCount++;
        expect(request.url.host, 'itunes.apple.com');
        expect(request.url.queryParameters['term'], '밤을 달리다 YOASOBI');
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'results': [
                {
                  'artistName': '다른 아티스트',
                  'previewUrl': 'https://example.com/other.m4a',
                },
                {
                  'artistName': 'YOASOBI',
                  'previewUrl': 'https://example.com/yoasobi.m4a',
                },
              ],
            }),
          ),
          200,
        );
      });

      final service = ItunesPreviewService(client: client);
      final first = await service.fetchPreviewUrl(
        title: '밤을 달리다',
        artist: 'YOASOBI',
      );
      final second = await service.fetchPreviewUrl(
        title: '밤을 달리다',
        artist: 'YOASOBI',
      );

      expect(first, 'https://example.com/yoasobi.m4a');
      expect(second, 'https://example.com/yoasobi.m4a');
      expect(callCount, 1);
    });

    test('예시 곡 제목일 때는 아티스트명으로 검색한다', () async {
      final client = MockClient((request) async {
        expect(request.url.queryParameters['term'], 'ヨルシカ');
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'results': [
                {
                  'artistName': 'ヨルシカ',
                  'previewUrl': 'https://example.com/yorushika.m4a',
                },
              ],
            }),
          ),
          200,
        );
      });

      final service = ItunesPreviewService(client: client);
      final url = await service.fetchPreviewUrl(
        title: '예시 곡 1',
        artist: 'ヨルシカ',
      );

      expect(url, 'https://example.com/yorushika.m4a');
    });

    test('검색 결과가 없으면 null을 반환하고 오류 응답 시 예외를 던진다', () async {
      final emptyClient = MockClient(
        (_) async => http.Response(jsonEncode({'results': []}), 200),
      );
      final emptyService = ItunesPreviewService(client: emptyClient);
      expect(
        await emptyService.fetchPreviewUrl(title: '없는곡', artist: '없는가수'),
        isNull,
      );

      final errorClient = MockClient((_) async => http.Response('error', 500));
      final errorService = ItunesPreviewService(client: errorClient);
      expect(
        () => errorService.fetchPreviewUrl(title: '곡', artist: '가수'),
        throwsException,
      );
    });
  });

  group('TrackPreviewController & TrackPreviewBar', () {
    test('트랙 재생, 30초 자동 정지, 일시정지/재개/중지가 정상 동작한다', () async {
      final fakePlayer = _FakePreviewAudioPlayer();
      final client = MockClient(
        (_) async => http.Response(
          jsonEncode({
            'results': [
              {
                'artistName': 'Ado',
                'previewUrl': 'https://example.com/ado.m4a',
              },
            ],
          }),
          200,
        ),
      );

      final controller = TrackPreviewController(
        previewService: ItunesPreviewService(client: client),
        playerFactory: () => fakePlayer,
      );

      const track = SampleTrack('신시대', 'Ado');
      await controller.toggleTrack(track);

      expect(fakePlayer.lastUrl, 'https://example.com/ado.m4a');
      expect(fakePlayer.playCount, 1);
      expect(controller.isPlaying, isTrue);
      expect(controller.isLoading, isFalse);
      expect(controller.errorMessage, isNull);

      fakePlayer.emitPosition(const Duration(seconds: 12));
      await Future<void>.delayed(Duration.zero);
      expect(controller.elapsedSeconds, 12);
      expect(controller.progress, closeTo(0.4, 0.001));

      await controller.pause();
      expect(controller.isPlaying, isFalse);
      expect(fakePlayer.pauseCount, 1);

      await controller.resume();
      expect(controller.isPlaying, isTrue);
      expect(fakePlayer.playCount, 2);

      fakePlayer.emitPosition(const Duration(seconds: 30));
      await Future<void>.delayed(Duration.zero);
      expect(controller.isPlaying, isFalse);
      expect(controller.elapsedSeconds, 30);

      await controller.stop();
      expect(controller.currentTrack, isNull);
      expect(fakePlayer.stopCount, 1);

      controller.dispose();
      expect(fakePlayer.disposed, isTrue);
    });

    test('음원을 찾지 못하면 에러 메시지를 표시한다', () async {
      final fakePlayer = _FakePreviewAudioPlayer();
      final client = MockClient(
        (_) async => http.Response(jsonEncode({'results': []}), 200),
      );
      final controller = TrackPreviewController(
        previewService: ItunesPreviewService(client: client),
        playerFactory: () => fakePlayer,
      );

      await controller.toggleTrack(const SampleTrack('미등록 곡', '미등록 가수'));

      expect(controller.isPlaying, isFalse);
      expect(controller.errorMessage, '미리듣기 음원을 찾지 못했어요.');
      controller.dispose();
    });

    testWidgets('TrackPreviewBar가 현재 곡과 iTunes 미리듣기 상태를 렌더링한다', (tester) async {
      final fakePlayer = _FakePreviewAudioPlayer();
      final client = MockClient(
        (_) async => http.Response(
          jsonEncode({
            'results': [
              {
                'artistName': 'Eve',
                'previewUrl': 'https://example.com/eve.m4a',
              },
            ],
          }),
          200,
        ),
      );
      final controller = TrackPreviewController(
        previewService: ItunesPreviewService(client: client),
        playerFactory: () => fakePlayer,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TrackPreviewBar(controller: controller),
          ),
        ),
      );

      await controller.toggleTrack(const SampleTrack('회회기담', 'Eve'));
      await tester.pump();

      expect(find.text('회회기담 · Eve'), findsOneWidget);
      expect(find.textContaining('30초 미리듣기 (iTunes)'), findsOneWidget);

      controller.dispose();
    });
  });
}
