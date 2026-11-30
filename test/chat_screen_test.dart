import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_app/chat_screen.dart';
import 'package:personal_app/matching.dart';

void main() {
  testWidgets('채팅 화면에 상대방 이름과 추천 대화 칩이 보인다', (WidgetTester tester) async {
    const dummyUser = SampleUser(
      name: '테스트 유저',
      artists: ['ヨルシカ', 'YOASOBI'],
      playlists: [],
    );
    const dummyMatch = MatchResult(
      user: dummyUser,
      common: ['ヨルシカ'],
      score: 0.5,
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: ChatScreen(match: dummyMatch),
      ),
    );

    expect(find.text('테스트 유저'), findsOneWidget);
    expect(find.text('취향 유사도 50% · 가상 대화 모드'), findsOneWidget);
    expect(find.text('ヨル시카'.contains('ヨルシカ') ? 'ヨルシカ' : 'ヨルシカ'), findsOneWidget);
    expect(find.text('공통 아티스트로 첫 대화를 시작해 보세요!'), findsOneWidget);
  });

  testWidgets('메시지를 입력하고 전송하면 말풍선이 화면에 추가된다', (WidgetTester tester) async {
    const dummyUser = SampleUser(
      name: '테스트 유저',
      artists: ['Ado'],
      playlists: [],
    );
    const dummyMatch = MatchResult(
      user: dummyUser,
      common: ['Ado'],
      score: 0.8,
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: ChatScreen(match: dummyMatch),
      ),
    );

    await tester.enterText(find.byType(TextField), '안녕하세요! Ado 좋아하세요?');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pump();

    expect(find.text('안녕하세요! Ado 좋아하세요?'), findsOneWidget);

    // 가상 응답 타이머(900ms) 동작 확인
    await tester.pump(const Duration(milliseconds: 1000));
    expect(find.textContaining('[예시 응답]'), findsOneWidget);
  });
}
