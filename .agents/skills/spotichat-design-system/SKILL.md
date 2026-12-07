---
name: spotichat-design-system
description: >-
  SpotiChat 앱의 다크 테마, 브랜드 컬러(#1DB954), 3상태 UI(로딩/성공/에러), 한국어 UX 톤앤매너를 일관되게 유지하기 위한 디자인 시스템 스킬.
  새 화면이나 위젯을 만들거나 기존 UI를 수정할 때 활성화한다.
---

# SpotiChat Design System Skill

SpotiChat 앱 전반의 시각적 일관성과 사용자 경험(UX) 품질을 유지하기 위한 프로젝트 전용 디자인 가이드입니다.

---

## 1. 컬러 & 테마 기준
- **기본 테마**: Material 3 다크 테마 (`Brightness.dark`)
- **브랜드 포인트 컬러**: Spotify 그린 `Color(0xFF1DB954)`
  - 주요 액션 버튼, 활성 재생 아이콘, 실시간 연결 배지 등에 사용합니다.
- **상태 보조 컬러**:
  - 경고/미연동 안내: `Colors.amber` / `Colors.orangeAccent`
  - 치명적 오류: `Colors.redAccent`
  - 보조 설명 텍스트: `Colors.grey`

## 2. 3상태 UI 세트 원칙 (로딩 · 성공 · 빈 값/에러)
데이터 조회, 네트워크 요청, 오디오 로드 등 비동기 UI를 구현할 때는 아래 3가지 상태를 항상 세트로 제공합니다.
- **로딩 중**: `CircularProgressIndicator` 또는 `LinearProgressIndicator`와 함께 진행 중인 작업 안내 문구 표시
- **성공 / 데이터 있음**: 핵심 정보 우선 노출, 긴 텍스트는 `maxLines` + `TextOverflow.ellipsis`로 레이아웃 깨짐 방지
- **빈 값 / 에러**: 원인 설명 + 사용자가 다음에 할 수 있는 행동(재시도, 닫기 등)을 친절하게 안내

## 3. 한국어 UX 라이팅 톤앤매너
- 모든 사용자 노출 문구는 자연스러운 **한국어 해요체**로 통일합니다.
  - 예: `'미리듣기 음원을 찾지 못했어요.'`, `'저장할 곡을 선택해 주세요'`
- 내부 개발 용어(예: `null`, `Exception`, `API 500`)를 그대로 노출하지 않고, 사용자 관점의 메시지로 변환해 보여줍니다.
- 아이콘 버튼(`IconButton`)에는 접근성과 테스트 식별을 위해 반드시 명확한 `tooltip`을 지정합니다.
