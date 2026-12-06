import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_app/chat_screen.dart';
import 'package:personal_app/main.dart';
import 'package:personal_app/match_detail.dart';
import 'package:personal_app/matching.dart';
import 'package:personal_app/playlist_store.dart';
import 'package:personal_app/spotify_service.dart';
import 'package:personal_app/supabase_config.dart';
import 'package:personal_app/supabase_repository.dart';

class FakeSupabaseRepository extends SupabaseRepository {
  final List<RealtimeMessage> _messages = [];
  final StreamController<List<RealtimeMessage>> _controller =
      StreamController<List<RealtimeMessage>>.broadcast();
  bool synced = false;

  @override
  Future<void> syncMyProfile({
    required String spotifyId,
    required String displayName,
    String? avatarUrl,
    required List<String> topArtists,
    required List<SamplePlaylist> playlists,
  }) async {
    synced = true;
  }

  @override
  Future<List<SampleUser>> fetchOtherUsers(String mySpotifyId) async => [
        const SampleUser(
          id: 'real_friend_1',
          name: '실제 친구 A',
          artists: ['YOASOBI'],
          playlists: [
            SamplePlaylist('친구 플리', [SampleTrack('밤을 달리다', 'YOASOBI')]),
          ],
          isSample: false,
        ),
      ];

  @override
  Future<void> ensureChatRoom(
    String mySpotifyId,
    String otherSpotifyId,
  ) async {}

  @override
  Stream<List<RealtimeMessage>> watchMessages(String roomId) async* {
    yield List.unmodifiable(_messages);
    yield* _controller.stream;
  }

  @override
  Future<void> sendMessage({
    required String roomId,
    required String senderId,
    required String text,
  }) async {
    _messages.add(
      RealtimeMessage(
        id: _messages.length + 1,
        senderId: senderId,
        text: text,
        createdAt: DateTime.now(),
      ),
    );
    _controller.add(List.unmodifiable(_messages));
  }
}

class FakeSpotifyService extends SpotifyService {
  bool _loggedIn = false;

  @override
  bool get isLoggedIn => _loggedIn;

  @override
  Future<void> login() async {
    _loggedIn = true;
  }

  @override
  void logout() {
    _loggedIn = false;
  }

  @override
  Future<Map<String, dynamic>> getMe() async => {
        'id': 'me123',
        'display_name': '테스트 유저',
      };

  @override
  Future<List<dynamic>> getPlaylists() async => [
        {
          'id': 'my_pl_1',
          'name': '내가 만든 플레이리스트',
          'tracks': {'total': 12},
        },
      ];

  @override
  Future<List<dynamic>> getTopArtists() async => [
        {
          'id': 'artist_1',
          'name': 'YOASOBI',
          'genres': ['j-pop'],
        },
      ];

  @override
  Future<List<Map<String, String>>> getPlaylistTracks(
    String playlistId, {
    int limit = 20,
  }) async =>
      const [
        {'title': '내 트랙 1', 'artist': 'YOASOBI'},
      ];

  @override
  Future<List<Map<String, String>>> getArtistTopTracks(
    String artistId, {
    String? artistName,
    int limit = 5,
  }) async =>
      const [
        {'title': '아이돌', 'artist': 'YOASOBI', 'album': 'THE BOOK 3'},
      ];
}

void main() {
  const sampleMatch = MatchResult(
    user: SampleUser(
      name: '예시 사용자 A',
      artists: ['YOASOBI', 'Ado'],
      playlists: [
        SamplePlaylist('테스트 플레이리스트', [
          SampleTrack('곡 1', 'YOASOBI'),
          SampleTrack('곡 2', 'OtherArtist'),
        ]),
      ],
    ),
    common: ['YOASOBI'],
    score: 0.5,
  );

  const emptyCommonMatch = MatchResult(
    user: SampleUser(
      name: '예시 사용자 Z',
      artists: ['IU'],
      playlists: [],
    ),
    common: [],
    score: 0.0,
  );

  testWidgets('MatchDetailScreen에서 플레이리스트 상세 화면으로 이동해 공통 칩을 표시한다', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: MatchDetailScreen(match: sampleMatch)),
    );

    expect(find.text('취향 유사도 50%'), findsOneWidget);
    expect(find.text('YOASOBI'), findsOneWidget);
    expect(find.text('테스트 플레이리스트'), findsOneWidget);

    await tester.tap(find.text('테스트 플레이리스트'));
    await tester.pumpAndSettle();

    expect(find.text('곡 1'), findsOneWidget);
    expect(find.text('곡 2'), findsOneWidget);
    expect(find.text('공통'), findsOneWidget);
    expect(find.textContaining('내 아티스트와 겹치는 곡 1곡'), findsOneWidget);
  });

  testWidgets('MatchDetailScreen에서 대화 시작 버튼으로 ChatScreen에 진입한다', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: MatchDetailScreen(match: sampleMatch)),
    );

    await tester.tap(find.text('대화 시작 (예시)'));
    await tester.pumpAndSettle();

    expect(find.text('예시 사용자 A와 대화 (예시)'), findsOneWidget);
    expect(find.text('YOASOBI 좋아하세요?'), findsOneWidget);
  });

  testWidgets('ChatScreen에서 추천 칩 선택 후 메시지 전송 시 예시 응답이 표시된다', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: ChatScreen(match: sampleMatch)),
    );

    // 빈 메시지는 전송되지 않아야 한다.
    await tester.tap(find.byIcon(Icons.send));
    await tester.pump();
    expect(find.text('YOASOBI 좋아하세요?'), findsOneWidget);

    // 시작 문구 칩을 누르면 입력창에 채워지고, 전송 시 내 메시지와 800ms 후 예시 응답이 나타난다.
    await tester.tap(find.text('YOASOBI 좋아하세요?'));
    await tester.pump();

    await tester.tap(find.byIcon(Icons.send));
    await tester.pump();

    expect(find.text('YOASOBI 좋아하세요?'), findsOneWidget);
    expect(find.text('[예시 응답] 저도 좋아해요!'), findsNothing);

    await tester.pump(const Duration(milliseconds: 800));
    await tester.pump();

    expect(find.text('[예시 응답] 저도 좋아해요!'), findsOneWidget);
  });

  testWidgets('공통 아티스트가 없는 ChatScreen은 안내 문구를 표시한다', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: ChatScreen(match: emptyCommonMatch)),
    );

    expect(find.text('공통 아티스트가 없어서 시작 문구가 없어요.'), findsOneWidget);
  });

  testWidgets('상대 플레이리스트에서 여러 곡을 선택해 저장하고 예시 곡을 미리 들어볼 수 있다', (
    WidgetTester tester,
  ) async {
    final store = PlaylistStore();
    await tester.pumpWidget(
      MaterialApp(home: MatchDetailScreen(match: sampleMatch, store: store)),
    );

    await tester.tap(find.text('테스트 플레이리스트'));
    await tester.pumpAndSettle();

    expect(find.text('저장할 곡을 선택해 주세요'), findsOneWidget);

    // 예시 곡 1 미리듣기 재생 및 시간 진행 확인
    await tester.tap(find.byTooltip('예시 곡 듣기').first);
    await tester.pump();

    expect(
      find.text('예시 미리듣기 (실제 음원 미포함) · 0:00 / 0:30'),
      findsOneWidget,
    );

    await tester.pump(const Duration(seconds: 2));
    expect(
      find.text('예시 미리듣기 (실제 음원 미포함) · 0:02 / 0:30'),
      findsOneWidget,
    );

    // 미리듣기 닫기
    await tester.tap(find.byTooltip('미리듣기 닫기'));
    await tester.pump();
    expect(find.textContaining('예시 미리듣기'), findsNothing);

    // 여러 곡(2곡) 선택 후 새 폴더를 만들어 저장
    await tester.tap(find.text('곡 1'));
    await tester.pump();
    await tester.tap(find.text('곡 2'));
    await tester.pump();

    expect(find.text('선택한 곡 저장 (2곡)'), findsOneWidget);
    await tester.tap(find.text('선택한 곡 저장 (2곡)'));
    await tester.pumpAndSettle();

    expect(find.text('선택한 2곡을 어디에 저장할까요?'), findsOneWidget);
    expect(find.text('새 플레이리스트 폴더 만들기'), findsOneWidget);

    await tester.tap(find.text('새 플레이리스트 폴더 만들기'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      '새벽 감성 모음',
    );
    await tester.tap(find.text('만들고 저장'));
    await tester.pumpAndSettle();

    expect(
      find.text("'새벽 감성 모음'에 '곡 1' 등 2곡을(를) 저장했어요."),
      findsOneWidget,
    );
    expect(
      find.text("'새벽 감성 모음'에 '곡 1' 등 2곡이(가) 저장되었어요. 홈 화면의 \"내가 저장한 플레이리스트\"에서 확인할 수 있어요."),
      findsOneWidget,
    );

    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('2곡 · 2곡 저장됨'), findsOneWidget);
  });

  testWidgets('HomeScreen에서 기존 내 플레이리스트에 여러 곡을 추가하고 홈에서 미리 들어볼 수 있다', (
    WidgetTester tester,
  ) async {
    final store = PlaylistStore();
    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(
          spotifyService: FakeSpotifyService(),
          playlistStore: store,
        ),
      ),
    );

    await tester.tap(find.text('Spotify로 로그인'));
    await tester.pumpAndSettle();

    // 취향이 비슷한 사용자의 플레이리스트에서 2곡 선택해 기존 내 플레이리스트('내가 만든 플레이리스트')에 저장한다.
    final verticalScrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.text('예시 사용자 A'),
      300,
      scrollable: verticalScrollable,
    );
    await tester.tap(find.text('예시 사용자 A'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('출근길 J-POP'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('예시 곡 1'));
    await tester.pump();
    await tester.tap(find.text('예시 곡 2'));
    await tester.pump();
    await tester.tap(find.text('선택한 곡 저장 (2곡)'));
    await tester.pumpAndSettle();

    // 기존 내 Spotify 플레이리스트 선택
    await tester.tap(find.text('내가 만든 플레이리스트'));
    await tester.pumpAndSettle();

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('내 Spotify 플레이리스트에 추가됨 · 2곡'),
      -300,
      scrollable: verticalScrollable,
    );
    expect(find.text('내 Spotify 플레이리스트에 추가됨 · 2곡'), findsOneWidget);
    expect(find.text('예시 곡 1'), findsOneWidget);
    expect(find.text('예시 곡 2'), findsOneWidget);

    // 홈 화면에서도 저장한 예시 곡을 미리 들어볼 수 있다.
    await tester.ensureVisible(find.byTooltip('예시 곡 듣기').first);
    await tester.pump();
    await tester.tap(find.byTooltip('예시 곡 듣기').first);
    await tester.pump();
    expect(find.textContaining('예시 미리듣기 (실제 음원 미포함)'), findsOneWidget);

    await tester.tap(find.byTooltip('미리듣기 닫기'));
    await tester.pump();
  });

  testWidgets('Supabase 연동 시 실제 사용자가 우선 표시되고 실시간 채팅을 전송할 수 있다', (
    WidgetTester tester,
  ) async {
    final repo = FakeSupabaseRepository();
    final store = PlaylistStore();

    expect(SupabaseConfig.isConfigured, isTrue);
    expect(SupabaseRepository.roomIdFor('user_b', 'user_a'), 'user_a_user_b');

    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(
          spotifyService: FakeSpotifyService(),
          playlistStore: store,
          supabaseRepository: repo,
        ),
      ),
    );

    await tester.tap(find.text('Spotify로 로그인'));
    await tester.pumpAndSettle();

    expect(repo.synced, isTrue);
    await tester.scrollUntilVisible(
      find.text('실제 친구 A'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('실제 친구 A'), findsOneWidget);
    expect(find.text('실제'), findsOneWidget);

    await tester.tap(find.text('실제 친구 A'));
    await tester.pumpAndSettle();

    expect(find.text('대화 시작'), findsOneWidget);
    await tester.tap(find.text('대화 시작'));
    await tester.pumpAndSettle();

    expect(find.text('Supabase 실시간 채팅이 연결되었어요.'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '안녕하세요!');
    await tester.tap(find.byIcon(Icons.send));
    await tester.pump();

    expect(find.text('안녕하세요!'), findsOneWidget);
    expect(find.text('[예시 응답] 저도 좋아해요!'), findsNothing);
  });

  testWidgets('내 플레이리스트와 자주 듣는 아티스트 카드를 누르면 수록곡과 대표곡 화면으로 이동한다', (
    WidgetTester tester,
  ) async {
    final store = PlaylistStore();
    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(
          spotifyService: FakeSpotifyService(),
          playlistStore: store,
        ),
      ),
    );

    await tester.tap(find.text('Spotify로 로그인'));
    await tester.pumpAndSettle();

    // 내 플레이리스트 카드 탭 -> 수록곡 확인
    await tester.tap(find.text('내가 만든 플레이리스트'));
    await tester.pumpAndSettle();

    expect(find.text('Spotify 수록곡'), findsOneWidget);
    expect(find.text('내 트랙 1'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    // 자주 듣는 아티스트 카드 탭 -> 대표곡 확인
    final verticalScrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.text('YOASOBI'),
      200,
      scrollable: verticalScrollable,
    );
    await tester.tap(find.text('YOASOBI'));
    await tester.pumpAndSettle();

    expect(find.text('대표곡'), findsOneWidget);
    expect(find.text('아이돌'), findsOneWidget);
    expect(find.text('YOASOBI · THE BOOK 3'), findsOneWidget);
  });
}
