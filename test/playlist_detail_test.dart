import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_app/matching.dart';
import 'package:personal_app/playlist_detail.dart';

// [🎯 Effective Dart] 적용: const 생성자, 로컬 타입 추론
void main() {
  testWidgets('플레이리스트 상세 화면에 이름, 생성자, 트랙 목록이 정상 렌더링된다',
      (WidgetTester tester) async {
    const samplePlaylist = SamplePlaylist(
      '감성 팝 모음',
      [
        SampleTrack('곡 1', 'ヨルシカ'),
        SampleTrack('곡 2', 'NewJeans'),
      ],
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: PlaylistDetailScreen(
          playlist: samplePlaylist,
          ownerName: '테스트 유저',
          commonArtists: ['ヨルシカ'],
        ),
      ),
    );

    expect(find.text('감성 팝 모음'), findsNWidgets(2)); // AppBar + Header Card
    expect(
      find.text('테스트 유저 · 2곡 중 내 아티스트와 겹치는 곡 1곡'),
      findsOneWidget,
    );
    expect(find.text('곡 1'), findsOneWidget);
    expect(find.text('곡 2'), findsOneWidget);
    expect(find.text('공통'), findsOneWidget); // ヨルシカ만 공통 칩
  });

  testWidgets('트랙을 선택하면 하단 저장 버튼이 활성화되고 미리듣기를 열 수 있다',
      (WidgetTester tester) async {
    const samplePlaylist = SamplePlaylist(
      '감성 팝 모음',
      [SampleTrack('곡 1', 'ヨルシカ')],
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: PlaylistDetailScreen(
          playlist: samplePlaylist,
          ownerName: '테스트 유저',
          commonArtists: ['ヨルシカ'],
        ),
      ),
    );

    await tester.tap(find.text('곡 1'));
    await tester.pump();
    expect(find.text('선택한 곡 저장 (1곡)'), findsOneWidget);

    await tester.tap(find.byTooltip('예시 곡 듣기'));
    await tester.pump();
    expect(find.byTooltip('미리듣기 닫기'), findsOneWidget);
  });
}
