import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_app/chat_screen.dart';
import 'package:personal_app/matching.dart';

// [🎯 Effective Dart] 적용: const 생성자, 로컬 타입 추론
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

    expect(find.text('테스트 유저와 대화 (예시)'), findsOneWidget);
    expect(find.textContaining('서버 연동 전:'), findsOneWidget);
    expect(find.text('ヨルシカ 좋아하세요?'), findsOneWidget);
    expect(find.text('공통 아티스트로 대화를 시작해 보세요.'), findsOneWidget);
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
    await tester.tap(find.byIcon(Icons.send));
    await tester.pump();

    expect(find.text('안녕하세요! Ado 좋아하세요?'), findsOneWidget);

    // 가상 응답 타이머(800ms) 동작 확인
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.text('[예시 응답] 저도 좋아해요!'), findsOneWidget);
  });
}
