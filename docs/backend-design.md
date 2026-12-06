# 백엔드 연동 설계 — SpotiChat

- 작성일: 2026-11-29
- 관련 문서: `docs/PRD.md` (FR-6, FR-7, FR-8), `docs/first-screen.md`
- 목적: 현재 예시 데이터(`lib/matching.dart`)와 로컬 화면(`lib/chat_screen.dart`)으로 구현된 프로토타입을 실제 사용자 간 매칭·플레이리스트 열람·실시간 채팅으로 전환하기 위한 구조 설계

---

## 1. 현재 구조와 연동 후 목표 비교

| 기능 | 현재 상태 (프로토타입) | 백엔드 연동 후 목표 |
|---|---|---|
| 내 프로필·아티스트·플레이리스트 | `SpotifyService`로 본인 데이터만 실시간 조회 | 로그인 시 내 취향 스냅샷을 DB에 저장·갱신 |
| 취향이 비슷한 사람 목록 (FR-6) | `sampleUsers` 4명과 `computeMatches`로 계산 | DB에 등록된 다른 실제 사용자와 Jaccard 유사도 계산 |
| 상대 플레이리스트 열람 (FR-8) | `SamplePlaylist` 고정 곡 목록 표시 | 상대가 공유 동의·동기화한 플레이리스트 트랙 조회 |
| 1:1 채팅 (FR-7) | `ChatScreen` 메모리 내 메시지 + `[예시 응답]` | DB 실시간 스트림으로 송수신 및 대화 내역 영구 저장 |

---

## 2. 백엔드 선택지 비교

1인 개발 Flutter 앱 기준에서 **Supabase**와 **Firebase**를 비교한다.

| 항목 | Supabase (PostgreSQL + Realtime) | Firebase (Firestore + Auth) |
|---|---|---|
| 실시간 채팅 구현 | `supabase.from('messages').stream(...)` | `snapshots()` 스트림 |
| 데이터 모델·매칭 계산 | SQL/RPC 또는 클라이언트 계산 모두 쉬움 | 문서형 조회 후 클라이언트 계산 |
| 서버리스 함수 무료 티어 | Edge Functions 무료 티어 포함 (카드 등록 불필요) | Cloud Functions는 Blaze(종량제) 전환 필요 |
| Flutter 생태계 | 공식 `supabase_flutter` 패키지 제공 | 공식 `firebase_core`, `cloud_firestore` 제공 |

- **권장**: 별도 결제 수단 등록 없이 Spotify 토큰 검증 함수(Edge Function)와 실시간 채팅까지 한 번에 테스트하려면 **Supabase**가 유리하다. 이미 Google/Firebase 계정을 쓰고 있고 서버 검증을 나중으로 미룬다면 **Firebase Firestore**도 빠르게 붙일 수 있다.

---

## 3. 데이터 스키마 설계

### 3.1 `users` (사용자 취향 프로필)
| 필드 | 타입 | 설명 |
|---|---|---|
| `spotify_id` (PK) | `text` | Spotify `/v1/me`의 `id` |
| `display_name` | `text` | 화면 표시 이름 |
| `avatar_url` | `text?` | 프로필 이미지 URL |
| `top_artists` | `text[]` | 정규화 전/후 Top 아티스트 이름 목록 |
| `updated_at` | `timestamp` | 마지막 Spotify 동기화 시각 |

### 3.2 `user_playlists` (공유 플레이리스트 스냅샷)
Spotify Web API는 타인의 **비공개** 플레이리스트를 직접 조회할 수 없으므로, 로그인한 본인 계정이 허용한 플레이리스트와 트랙 목록을 로그인 시점에 저장해 둔다.

| 필드 | 타입 | 설명 |
|---|---|---|
| `id` (PK) | `text` | `${owner_spotify_id}_${spotify_playlist_id}` |
| `owner_spotify_id` | `text` (FK) | `users.spotify_id` |
| `name` | `text` | 플레이리스트 이름 |
| `tracks` | `jsonb` | `[{"title": "...", "artist": "..."}]` |
| `updated_at` | `timestamp` | 동기화 시각 |

### 3.3 `chat_rooms` & `messages` (1:1 채팅)
- **`chat_rooms`**
  - `room_id` (PK): 두 `spotify_id`를 사전순 정렬해 `${idA}_${idB}`로 생성 (같은 두 사용자 간 중복 방 방지)
  - `participant_a`, `participant_b`: 각 사용자의 `spotify_id`
  - `last_message`, `updated_at`: 목록 요약용
- **`messages`**
  - `id` (PK), `room_id` (FK), `sender_id`, `text`, `created_at`

---

## 4. 인증 및 보안 흐름

클라이언트가 보낸 `spotify_id`를 서버 검증 없이 그대로 DB에 신뢰하면 타인 사칭이 가능하다. 아래 순서로 세션 검증을 붙인다.

1. 앱이 기존처럼 Spotify PKCE 로그인으로 `access_token`을 받는다 (`lib/spotify_service.dart`).
2. 앱이 백엔드 엔드포인트(예: Supabase Edge Function `/auth/spotify`)에 `access_token`을 전달한다.
3. 백엔드가 `https://api.spotify.com/v1/me`를 호출해 실제 `spotify_id`를 확인한 뒤 해당 ID용 세션 토큰(JWT)을 발급한다.
4. DB 보안 규칙(RLS / Security Rules)에서:
   - `users`, `user_playlists`: 인증된 사용자는 읽기 가능, 쓰기는 `auth.uid == spotify_id` 본인만 허용.
   - `chat_rooms`, `messages`: `participant_a` 또는 `participant_b`에 포함된 사용자만 읽기·쓰기 허용.

---

## 5. 기존 코드 리팩토링 매핑

현재 예시 데이터 타입(`SampleUser`, `SamplePlaylist`, `SampleTrack`)을 도메인 모델로 일반화하면 UI 변경을 최소화할 수 있다.

1. **`lib/spotify_service.dart`**
   - 플레이리스트 내 트랙 조회 메서드(`getPlaylistTracks(String playlistId)`) 추가.
   - `AuthorizationTokenRequest` 결과의 `refreshToken` 및 만료 시각을 보관해 401 응답 시 갱신 처리 추가.
2. **`lib/matching.dart`**
   - `SampleUser` / `SamplePlaylist` / `SampleTrack`을 일반 모델(`UserProfile`, `UserPlaylist`, `TrackItem`)로 바꾸거나 공통 인터페이스로 분리.
   - `computeMatches(List<String> myArtists, List<UserProfile> candidates)` 형태로 외부 후보 목록을 받도록 변경 (테스트 시에는 `sampleUsers`를 전달).
3. **`lib/match_detail.dart` & `lib/playlist_detail.dart`**
   - 실데이터 연결 시 상단 예시 데이터 안내 배너를 `match.user.isSample` 여부에 따라 조건부 표시로 변경.
4. **`lib/chat_screen.dart`**
   - `_messages` 메모리 리스트와 `showSampleReply` 타이머를 `ChatRepository` 스트림 구독(`StreamBuilder`) 및 DB 전송 호출로 교체.

---

## 6. Spotify 개발 모드 제약 대응

- Spotify 개발자 대시보드의 **Development Mode**에서는 대시보드 `User Management`에 등록된 사용자(최대 25명)만 OAuth 로그인과 Web API 호출이 가능하다.
- **단기 (수업·시연·다계정 검증)**: 테스트 참여자의 이름과 Spotify 계정 이메일을 대시보드에 등록해 2~5개 실제 계정으로 매칭·플레이리스트 열람·채팅을 검증한다.
- **장기 (일반 사용자 공개)**: Spotify `Quota Extension` 심사 신청이 필요하다. 단, 심사 통과 조건과 개인 앱 허용 여부를 먼저 확인해야 한다.
