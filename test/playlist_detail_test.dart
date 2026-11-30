import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_app/matching.dart';
import 'package:personal_app/playlist_detail.dart';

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
    expect(find.textContaining('생성자: 테스트 유저 · 총 2곡'), findsOneWidget);
    expect(find.text('곡 1'), findsOneWidget);
    expect(find.text('곡 2'), findsOneWidget);
    expect(find.text('공통'), findsOneWidget); // ヨルシカ만 공통 칩
  });

  testWidgets('트랙의 대화하기 버튼을 탭하면 채팅 화면으로 네비게이션된다',
      (WidgetTester tester) async {
    const samplePlaylist = SamplePlaylist(
      '감성 팝 모음',
      [SampleTrack('곡 1', 'ヨルシカ')],
    );
    const dummyUser = SampleUser(
      name: '테스트 유저',
      artists: ['ヨルシカ'],
      playlists: [samplePlaylist],
    );
    const dummyMatch = MatchResult(
      user: dummyUser,
      common: ['ヨルシカ'],
      score: 0.7,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: PlaylistDetailScreen(
          playlist: samplePlaylist,
          ownerName: dummyUser.name,
          commonArtists: dummyMatch.common,
          match: dummyMatch,
        ),
      ),
    );

    final chatIcon = find.byTooltip('이 곡으로 대화하기');
    expect(chatIcon, findsOneWidget);

    await tester.tap(chatIcon);
    await tester.pumpAndSettle();

    expect(find.text('취향 유사도 70% · 가상 대화 모드'), findsOneWidget);
  });
}
