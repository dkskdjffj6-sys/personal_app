# 13주차 · 교재 읽기와 적용 과제
2022136004 김태현
- **과제 제출 경로**: `과제/13주차`
- **저장소**: [https://github.com/dkskdjffj6-sys/personal_app](https://github.com/dkskdjffj6-sys/personal_app)
- **변경 커밋 링크**: [commit da7a913](https://github.com/dkskdjffj6-sys/personal_app/commit/da7a913)
- **적용 스킬 경로**: [`.agents/skills/effective-dart/SKILL.md`](../../.agents/skills/effective-dart/SKILL.md) 및 [`.agents/skills/github-push/SKILL.md`](../../.agents/skills/github-push/SKILL.md)

---

## 1. 책에서 확인 (교재 16.2 ~ 16.3절)

### 1) 테스트 범위의 비교 (16.2절)
교재 16.2절에서는 플러터 테스트를 세 가지 범위로 구분하여 설명합니다:
- **단위 테스트 (Unit Test)**: 함수, 메서드, 클래스 단일 로직 단위가 올바르게 동작하는지 격리하여 검증합니다. 외부 환경(UI 렌더링, 네트워크 등)에 의존하지 않아 실행 속도가 가장 빠릅니다.
- **위젯 테스트 (Widget Test / 컴포넌트 테스트)**: 개별 위젯을 화면에 가상으로 렌더링하고, 텍스트·버튼 등의 존재 여부와 사용자 탭·입력 같은 상호작용에 따른 위젯 트리(UI 상태)의 변화를 검증합니다. 실제 기기나 에뮬레이터 없이도 고속으로 UI 인터랙션을 검증할 수 있습니다.
- **통합 테스트 (Integration Test)**: 실제 에뮬레이터나 실기기에서 전체 앱을 패키징하여 구동하고, 백엔드 연동 및 전체 화면 전환 흐름을 종단 간(End-to-End)으로 검증합니다. 가장 신뢰도가 높으나 실행 비용과 시간이 큽니다.

### 2) AAA (Arrange - Act - Assert) 테스트 패턴 (16.3.1절)
16.3.1절에 따르면 테스트는 일관된 3단계 흐름을 거쳐야 합니다:
1. **준비 (Arrange)**: 테스트가 동작하기 위한 초기 객체 생성, 더미 데이터 주입, 위젯 렌더링(`pumpWidget`) 등 **시작 상태**를 설정합니다.
2. **실행 (Act)**: 사용자의 행동을 흉내 내어 버튼을 탭(`tap`)하거나 텍스트를 입력(`enterText`)하고, 프레임을 진행(`pump`)시킵니다.
3. **검증 (Assert)**: 실행 결과로 나타난 실제 상태(`find.text(...)`)가 기대한 결과와 일치하는지(`expect(..., findsOneWidget)`) 비교하여 판정합니다.

---

## 2. 내 앱의 사례 (SpotiChat - FR-7 채팅 기능)

### 1) PRD 관련 요구사항 문장
- **기능 정의 ([docs/PRD.md 6. 기능 - FR-7](../../docs/PRD.md))**:
  > "FR-7: 취향이 비슷한 사용자와 채팅 (공통 아티스트 기반 추천 칩, 취향 페르소나 가상 응답)"
- **핵심 가치**:
  > "Spotify 취향 데이터를 바탕으로, 취향이 비슷한 사람과 플레이리스트를 보며 바로 대화할 수 있게 한다."

### 2) 시작 상태 (준비, Arrange)
- 취향 공통 아티스트로 `'Ado'`를 공유하는 매칭 상대(`SampleUser(name: '테스트 유저', artists: ['Ado'])`)의 정보로 `MatchResult(common: ['Ado'], score: 0.8)` 객체를 준비합니다.
- `tester.pumpWidget`을 통해 `ChatScreen(match: dummyMatch)`을 가상 화면에 마운트합니다.
- 초기 상태에서는 입력창과 전송 버튼이 비어 있고 대화 메시지 목록이 비어 있습니다.

### 3) 실행 방법 (실행, Act)
- `find.byType(TextField)`를 찾아 텍스트 필드에 사용자가 `'안녕하세요! Ado 좋아하세요?'`를 입력합니다(`tester.enterText`).
- 전송 아이콘 버튼(`Icons.send_rounded`)을 탭합니다(`tester.tap`).
- `tester.pump()`를 호출하여 메시지가 화면에 즉시 추가되는 프레임을 갱신합니다.
- 900ms 후 도착하도록 예약된 상대방의 가상 페르소나 응답을 받기 위해 `tester.pump(const Duration(milliseconds: 1000))`로 시간을 경과시킵니다.

---

## 3. 실행 근거 (기대·실제 결과와 판정, 실행 출력)

### 1) 기대 결과 vs 실제 결과 판정 대조표

| 단계 | 항목 | 기대 결과 (PRD 기준) | 실제 결과 | 판정 |
| :---: | :--- | :--- | :--- | :---: |
| **Assert 1** | 내가 보낸 메시지 | 입력한 `'안녕하세요! Ado 좋아하세요?'` 말풍선이 화면에 1개 나타나야 함 | `find.text('안녕하세요! Ado 좋아하세요?')` 발견 (1개) | **성공 (Pass)** |
| **Assert 2** | 상대방 페르소나 응답 | 900ms 후 상대방의 예시 응답(`[예시 응답] ...`) 말풍선이 목록에 나타나야 함 | `find.textContaining('[예시 응답]')` 발견 (1개) | **성공 (Pass)** |

### 2) 실제 자동 테스트 코드 ([`test/chat_screen_test.dart`](../../test/chat_screen_test.dart))
```dart
testWidgets('메시지를 입력하고 전송하면 말풍선이 화면에 추가된다', (WidgetTester tester) async {
  // [1. 준비 (Arrange)]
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

  // [2. 실행 (Act)]
  await tester.enterText(find.byType(TextField), '안녕하세요! Ado 좋아하세요?');
  await tester.tap(find.byIcon(Icons.send_rounded));
  await tester.pump();

  // [3. 검증 (Assert) - 내 메시지 표시 확인]
  expect(find.text('안녕하세요! Ado 좋아하세요?'), findsOneWidget);

  // [2-2. 실행 (Act) - 가상 응답 타이머 900ms 경과]
  await tester.pump(const Duration(milliseconds: 1000));

  // [3-2. 검증 (Assert) - 상대방 가상 페르소나 응답 도착 확인]
  expect(find.textContaining('[예시 응답]'), findsOneWidget);
});
```

### 3) 실제 에뮬레이터 구동 화면 (수동 검증)

실제 Android 에뮬레이터 환경에서 Spotify 로그인 후 취향 일치 유저('예시 사용자 B')와의 채팅 화면에 진입하여 메시지(`Rokudenashi 노래 중에서 어떤 곡 가장 좋아하세요?`)를 전송하고, 상대방의 취향 기반 페르소나 응답(`[예시 응답] 맞아요! Rokudenashi 노래 정말 자주 들어요. 취향이 통하네요 🎵`)이 정상 도착한 구동 화면입니다.

<p align="center">
  <img src="./chat_screen.png" alt="실제 에뮬레이터 채팅 구동 화면" width="360" />
</p>

### 4) 실제 터미널 실행 출력 및 자동 테스트 증빙 화면

![테스트 실행 결과 화면](./test_result.png)

```text
PS C:\Users\412-13\flutter_apps\A\personal_app-main> flutter test --no-pub
00:01 +0: C:/Users/412-13/flutter_apps/A/personal_app-main/test/chat_screen_test.dart: 채팅 화면에 상대방 이름과 추천 대화 칩이 보인다
00:01 +1: C:/Users/412-13/flutter_apps/A/personal_app-main/test/chat_screen_test.dart: 채팅 화면에 상대방 이름과 추천 대화 칩이 보인다
00:01 +2: C:/Users/412-13/flutter_apps/A/personal_app-main/test/chat_screen_test.dart: 채팅 화면에 상대방 이름과 추천 대화 칩이 보인다
00:01 +3: C:/Users/412-13/flutter_apps/A/personal_app-main/test/chat_screen_test.dart: 채팅 화면에 상대방 이름과 추천 대화 칩이 보인다
00:01 +4: C:/Users/412-13/flutter_apps/A/personal_app-main/test/playlist_detail_test.dart: 플레이리스트 상세 화면에 이름, 생성자, 트랙 목록이 정상 렌더링된다
00:01 +5: C:/Users/412-13/flutter_apps/A/personal_app-main/test/widget_test.dart: 첫 화면에 로그인 버튼이 보인다
00:01 +6: C:/Users/412-13/flutter_apps/A/personal_app-main/test/chat_screen_test.dart: 메시지를 입력하고 전송하면 말풍선이 화면에 추가된다
00:01 +7: C:/Users/412-13/flutter_apps/A/personal_app-main/test/playlist_detail_test.dart: 트랙의 대화하기 버튼을 탭하면 채팅 화면으로 네비게이션된다
00:01 +8: C:/Users/412-13/flutter_apps/A/personal_app-main/test/playlist_detail_test.dart: 트랙의 대화하기 버튼을 탭하면 채팅 화면으로 네비게이션된다
00:01 +8: All tests passed!
```

---

## 4. 확인 기준 (검사 방식 선택 이유 및 이력)

### 1) 단위 테스트 vs 위젯 테스트 선택 이유
- **선택: 위젯 테스트 (Widget Test)**
- **이유**:
  - 만약 메시지 객체 생성이나 단순 텍스트 포맷팅 함수만 확인하고자 했다면 **단위 테스트**가 적합했을 것입니다.
  - 하지만 본 사례는 **"사용자가 텍스트 필드에 글을 치고 전송 아이콘을 눌렀을 때, 화면의 `ListView`에 말풍선 위젯이 렌더링되고, 일정 시간 경과 후 상대방 응답이 화면에 추가되는지"**라는 **UI 조작 및 상태 변화**를 직접 검증해야 하는 요구사항(FR-7)입니다.
  - 따라서 위젯 트리 위에서 실제 탭과 타이머 진행을 시뮬레이션할 수 있는 **위젯 테스트(`testWidgets`)가 가장 정확하고 직접적인 검증 방식**입니다.

### 2) 수동 검사와 자동 테스트의 비교
- **수동 검사 방식**: Android 에뮬레이터를 켜고 마우스로 텍스트 필드를 클릭해 가상 키보드로 타이핑한 뒤 전송 버튼을 누르고 말풍선이 올라오는지 눈으로 확인. (매 빌드마다 1~2분이 소요되고 오동작 확인이 번거로움)
- **자동 위젯 테스트**: `flutter test`를 통해 브라우저나 에뮬레이터 부팅 없이 단 0.8초 만에 메모리 상에서 위젯 트리를 구축하고 탭/타이머/말풍선 렌더링을 100% 자동 검증.

### 3) 스킬 경로 및 변경 커밋
- **적용 스킬**:
  - [`.agents/skills/effective-dart/SKILL.md`](../../.agents/skills/effective-dart/SKILL.md): Style, Documentation, Usage, Design 4대 기준 준수 (const 생성자 최적화, 불변 모델, 위젯 분리)
  - [`.agents/skills/github-push/SKILL.md`](../../.agents/skills/github-push/SKILL.md): 작업 완료 후 사용자 사전 동의를 거쳐 깃허브 원격 저장소에 안전 푸시
- **제출 및 변경 커밋 링크**:
  - 저장소: [https://github.com/dkskdjffj6-sys/personal_app](https://github.com/dkskdjffj6-sys/personal_app)
  - 커밋 주소: [https://github.com/dkskdjffj6-sys/personal_app/commit/da7a913](https://github.com/dkskdjffj6-sys/personal_app/commit/da7a913)
  - 커밋 메시지: `feat: complete FR-7, FR-8, Spotify DTOs, Effective Dart and unit/widget tests`
