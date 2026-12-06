---
name: effective-dart
description: >-
  Effective Dart (Style, Documentation, Usage, Design) guidelines for Dart and Flutter vibe coding.
  Activate proactively whenever the user asks to write, generate, edit, refactor, or vibe code Dart or Flutter code.
  Always notify the user BOTH in chat (`> 🎯 **[Effective Dart Vibe Mode 발동]**`) AND inside the Dart code (`// [🎯 Effective Dart] 적용: ...`).
---

# Effective Dart Vibe Coding Skill

Dart 및 Flutter 코드를 작성·수정·리팩토링(바이브코딩)할 때 **Effective Dart 4대 기준(Style, Documentation, Usage, Design)**을 적극적으로 적용하기 위한 프로젝트 전용 스킬입니다.

---

## 🔔 이중 발동 알림 규칙 (필수: 채팅 + 코드)

이 스킬이 적용되어 Dart/Flutter 코드를 작성하거나 수정할 때는 **반드시 아래 두 곳 모두에 발동 사실을 알립니다.**

### 1. 채팅 응답 내 알림
코드 작성/수정 내용을 설명하는 응답(또는 해당 코드 섹션) 시작 부분에 아래 배지를 표시하고, 이번에 적용한 핵심 규칙을 1~3줄로 요약합니다.

```markdown
> 🎯 **[Effective Dart Vibe Mode 발동]**
```

### 2. Dart 코드 내 알림
생성하거나 수정한 Dart 파일의 **상단 또는 수정한 클래스·함수·위젯 블록 바로 위**에 아래 형식의 주석을 남깁니다.

```dart
// [🎯 Effective Dart] 적용: const 생성자, 로컬 타입 추론, /// 문서 주석
```

- 기존 파일의 관련 없는 주석·문서 주석은 보존합니다.
- 같은 파일에 이미 `// [🎯 Effective Dart]` 주석이 있다면 중복으로 여러 개 쌓지 말고, 필요 시 해당 주석의 적용 규칙 목록만 최신 상태로 갱신합니다.

---

## 🚀 바이브코딩 핵심 적용 기준

세부 체크리스트는 [Effective Dart 체크리스트](./references/effective_dart_checklist.md)를 참고하세요.

### 1. Style (스타일 & 네이밍)
- **명명 규칙**:
  - `UpperCamelCase`: 클래스, enum, typedef, extension (`ChatBubble`, `MatchStatus`)
  - `lowerCamelCase`: 변수, 매개변수, 함수, getter/setter (`commonArtists`, `fetchPlaylists()`)
  - `lowercase_with_underscores`: 파일명, 라이브러리명, import 별칭 (`chat_screen.dart`, `spotify_service.dart`)
- **포맷 & 문법**:
  - 위젯 인자와 다중 줄 컬렉션 끝에 trailing comma(`,`)를 붙여 `dart format` 정렬을 유지합니다.
  - 문자열은 특별한 이유가 없으면 작은따옴표(`'...'`)를 우선 사용합니다.
  - `new` 키워드는 생략합니다.

### 2. Documentation (문서화)
- 공개 API(클래스, public 메서드/필드)에는 `///` 문서 주석을 작성합니다. (`/* ... */` 블록 주석은 문서화 용도로 쓰지 않습니다.)
- 문서 주석 첫 줄은 **한 문장 요약**으로 작성하고, 추가 설명이 있으면 빈 줄 한 줄로 분리합니다.
- 함수/메서드 설명은 명령형 대신 **명사구 또는 3인칭 비명령형 동사구**로 작성합니다(예: `/// 사용자 프로필을 반환합니다.`).
- 코드 내 다른 심볼을 언급할 때는 `[ClassName]`처럼 대괄호로 감쌉니다.

### 3. Usage (언어 기능 & Flutter 활용)
- **타입 & `const`**:
  - 초기화되는 지역 변수는 `final`/`var`로 타입 추론을 활용하고 불필요한 중복 타입 표기를 피합니다.
  - 함수·메서드 반환 타입과 public 시그니처 타입은 명시합니다.
  - `dynamic` 사용을 지양하고, 불변 위젯·객체는 `const` 생성자(`const MyWidget({super.key, ...});`)를 적극 사용합니다.
- **Null Safety & 컬렉션**:
  - `!` (null assertion) 대신 `?.`, `??`, 지역 변수 승격(promotion)을 우선합니다.
  - 빈 값 확인은 `length == 0` 대신 `.isEmpty` / `.isNotEmpty`를 사용합니다.
  - 위젯 트리에서는 `.map().toList()` 체인보다 collection `if` / `for` 및 spread(`...`)를 우선합니다.

### 4. Design (API & 위젯 구조 설계)
- `static` 멤버만 있는 유틸리티 클래스 대신 top-level 함수·상수를 사용합니다.
- 메서드 1개짜리 추상 클래스 대신 함수 타입(`typedef` 또는 `VoidCallback` 등)을 사용합니다.
- 인터페이스로 설계되지 않은 일반 클래스에 대한 `implements`를 피합니다.
- UI가 커지면 `Widget _build...()` helper 메서드를 늘리기보다 작고 단일 책임인 `StatelessWidget` / `StatefulWidget`으로 분리합니다.

---

## ✅ 완료 전 자체 검증

1. 가능한 경우 `flutter analyze` 또는 `dart analyze`를 실행해 린트·경고가 없는지 확인합니다.
2. **채팅 응답**에 `> 🎯 **[Effective Dart Vibe Mode 발동]**` 배지가 포함되었는지 확인합니다.
3. **생성/수정한 Dart 코드** 안에 `// [🎯 Effective Dart] 적용: ...` 주석이 포함되었는지 확인합니다.
