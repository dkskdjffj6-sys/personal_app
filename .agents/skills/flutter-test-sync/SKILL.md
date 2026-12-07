---
name: flutter-test-sync
description: >-
  Flutter UI, 모델, 컨트롤러 변경 시 관련 테스트를 자동으로 탐색·동기화하고 전체 테스트 스위트 통과를 보장하는 스킬.
  위젯 시그니처, 화면 텍스트, 상태 관리 로직을 수정하거나 새 기능을 추가할 때 활성화한다.
---

# Flutter Test Sync Skill

UI 문구, 위젯 생성자, 모델 구조가 바뀔 때 기존 테스트가 뒤처져 깨지는 것을 방지하고, 외부 의존성이 테스트 환경에서 안전하게 동작하도록 유지하기 위한 프로젝트 전용 스킬입니다.

---

## 1. 수정 전 영향 범위 탐색
- 위젯, 모델, 컨트롤러의 시그니처나 UI 문구를 변경하기 전에 `lib/`과 `test/` 전체에서 해당 심볼·문구를 먼저 검색합니다.
  - 예: `Select-String -Path lib\*.dart,test\*.dart -Pattern "ClassName"`
- 변경으로 영향을 받는 기존 테스트 파일(`test/*_test.dart`)을 작업 체크리스트에 함께 포함합니다.

## 2. 테스트 친화적 의존성 주입 (DI)
- HTTP 클라이언트(`http.Client`), 오디오 플레이어(`AudioPlayer`), Supabase 저장소 등 플랫폼 채널이나 네트워크에 의존하는 코드는 **생성자에서 선택적 매개변수로 주입**할 수 있게 설계합니다.
- 기본 생성자(`MyController()`)는 기존 호출부 호환을 위해 유지하되, 테스트에서는 Fake/Mock 객체를 주입해 VM 환경에서도 `MissingPluginException`이나 HTTP 400 오류 없이 결정적으로 검증할 수 있게 합니다.

## 3. 테스트 문구·동작 현행화
- UI 문구, 버튼 툴팁, 아이콘이 변경되면 관련 `testWidgets`의 `find.text`, `find.byTooltip`, `find.byIcon` 기대값을 즉시 함께 업데이트합니다.
- 비동기 타이머/스트림이 포함된 테스트는 `tester.pump(Duration(...))` 또는 `await Future<void>.delayed(...)`로 상태 전환 완료 시점까지 검증합니다.

## 4. 완료 기준 (전체 통과 원칙)
- 부분 테스트만 실행하고 끝내지 않습니다.
- 작업 완료 전 반드시 아래 두 명령을 프로젝트 전체 대상으로 실행해 모두 통과해야 합니다:
  1. `flutter analyze` → `No issues found!`
  2. `flutter test` → `All tests passed!`
