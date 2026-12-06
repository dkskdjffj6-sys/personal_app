# Effective Dart 요약 체크리스트

공식 문서: https://dart.dev/effective-dart

## 1. Style (`https://dart.dev/effective-dart/style`)
- **DO**: 타입명은 `UpperCamelCase`, 멤버/변수/함수는 `lowerCamelCase`, 파일/패키지명은 `lowercase_with_underscores`.
- **DO**: `dart format` 포맷 준수, `import` 순서(`dart:` → `package:` → 상대 경로) 유지.
- **PREFER**: 단일 인용부호(`'...'`), 2단어 이상 약어도 일반 단어처럼 표기(`HttpConnection`, `UiState`).

## 2. Documentation (`https://dart.dev/effective-dart/documentation`)
- **DO**: public 멤버·타입에 `///` 문서 주석 사용, 첫 문장 요약 후 빈 줄로 본문 분리.
- **DON'T**: `/* ... */` 블록 주석으로 문서 작성 금지.
- **PREFER**: 함수 설명은 3인칭 동사구/명사구, 코드 요소 참조는 `[SymbolName]` 사용.
- **AVOID**: 과도한 마크다운 장식이나 HTML 태그(`<code>`, `<br>`) 사용.

## 3. Usage (`https://dart.dev/effective-dart/usage`)
- **DO**: `?.`, `??`, `.isEmpty`/`.isNotEmpty`, collection `if`/`for` 활용.
- **DON'T**: 불필요한 `new` 키워드, 초기화 변수에 `= null` 명시 금지.
- **PREFER**: `final` + 타입 추론(지역 변수), `const` 생성자, 함수/메서드 반환 타입 명시.
- **AVOID**: 이유 없는 `dynamic`, 확인되지 않은 `!` 연산자, `async` 함수의 불필요한 `Future` 래핑.

## 4. Design (`https://dart.dev/effective-dart/design`)
- **DO**: 일관된 네이밍(예: `to...`/`as...` 변환 메서드 규칙)과 단일 책임 위젯 분리.
- **AVOID**: `static` 멤버만 담은 클래스, 단일 메서드 추상 클래스(함수 타입으로 대체), 의도되지 않은 클래스 `implements`.
- **CONSIDER**: 생성자 매개변수가 많아질 경우 `required` named parameter 활용.
