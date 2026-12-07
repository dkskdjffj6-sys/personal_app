// 예시 데이터: 실제 곡 정보가 아니라 화면 확인용 고정 값입니다.
class SampleTrack {
  final String title;
  final String artist;

  const SampleTrack(this.title, this.artist);
}

class SamplePlaylist {
  final String name;
  final List<SampleTrack> tracks;

  const SamplePlaylist(this.name, this.tracks);
}

// 사용자: 실제 사용자(isSample: false) 또는 화면 확인용 예시 사용자(isSample: true)
class SampleUser {
  final String? id;
  final String name;
  final List<String> artists;
  final List<SamplePlaylist> playlists;
  final bool isSample;

  const SampleUser({
    this.id,
    required this.name,
    required this.artists,
    required this.playlists,
    this.isSample = true,
  });
}

// 아티스트 이름은 Spotify 표기와 같아야 겹침으로 계산됩니다.
const List<SampleUser> sampleUsers = [
  SampleUser(
    name: '예시 사용자 A',
    artists: ['ヨルシカ', 'tayori', 'YOASOBI', 'Ado', 'Eve'],
    playlists: [
      SamplePlaylist('출근길 J-POP', [
        SampleTrack('예시 곡 1', 'ヨルシカ'),
        SampleTrack('예시 곡 2', 'YOASOBI'),
        SampleTrack('예시 곡 3', 'Ado'),
        SampleTrack('예시 곡 4', 'tayori'),
        SampleTrack('예시 곡 5', 'Eve'),
      ]),
      SamplePlaylist('비 오는 날', [
        SampleTrack('예시 곡 1', 'tayori'),
        SampleTrack('예시 곡 2', 'ヨルシカ'),
        SampleTrack('예시 곡 3', 'Eve'),
        SampleTrack('예시 곡 4', 'YOASOBI'),
      ]),
    ],
  ),
  SampleUser(
    name: '예시 사용자 B',
    artists: ['Rokudenashi', 'back number', 'ヨルシカ', 'Official髭男dism'],
    playlists: [
      SamplePlaylist('새벽 감성', [
        SampleTrack('예시 곡 1', 'Rokudenashi'),
        SampleTrack('예시 곡 2', 'back number'),
        SampleTrack('예시 곡 3', 'ヨルシカ'),
        SampleTrack('예시 곡 4', 'Official髭男dism'),
      ]),
      SamplePlaylist('밴드 사운드 모음', [
        SampleTrack('예시 곡 1', 'back number'),
        SampleTrack('예시 곡 2', 'Rokudenashi'),
        SampleTrack('예시 곡 3', 'Official髭男dism'),
        SampleTrack('예시 곡 4', 'ヨルシカ'),
        SampleTrack('예시 곡 5', 'Rokudenashi'),
      ]),
    ],
  ),
  SampleUser(
    name: '예시 사용자 C',
    artists: ['BTS', 'IU', 'NewJeans', 'aespa'],
    playlists: [
      SamplePlaylist('운동할 때 K-POP', [
        SampleTrack('예시 곡 1', 'BTS'),
        SampleTrack('예시 곡 2', 'aespa'),
        SampleTrack('예시 곡 3', 'NewJeans'),
        SampleTrack('예시 곡 4', 'BTS'),
      ]),
      SamplePlaylist('댄스 모음', [
        SampleTrack('예시 곡 1', 'NewJeans'),
        SampleTrack('예시 곡 2', 'IU'),
        SampleTrack('예시 곡 3', 'aespa'),
      ]),
    ],
  ),
  SampleUser(
    name: '예시 사용자 D',
    artists: ['tayori', 'ヨルシカ', 'Rokudenashi', 'ずっと真夜中でいいのに。'],
    playlists: [
      SamplePlaylist('잔잔한 밤', [
        SampleTrack('예시 곡 1', 'tayori'),
        SampleTrack('예시 곡 2', 'ずっと真夜中でいいのに。'),
        SampleTrack('예시 곡 3', 'ヨルシカ'),
        SampleTrack('예시 곡 4', 'Rokudenashi'),
      ]),
      SamplePlaylist('집중할 때 듣는 노래', [
        SampleTrack('예시 곡 1', 'ヨルシカ'),
        SampleTrack('예시 곡 2', 'tayori'),
        SampleTrack('예시 곡 3', 'ずっと真夜中でいいのに。'),
      ]),
    ],
  ),
];

class MatchResult {
  final SampleUser user;
  final List<String> common;
  final double score; // 0.0 ~ 1.0

  const MatchResult({
    required this.user,
    required this.common,
    required this.score,
  });
}

String _norm(String s) => s.trim().toLowerCase();

// 유사도 = 공통 아티스트 수 / 두 사람 아티스트를 합친 수 (Jaccard 유사도)
// 실제 사용자(isSample == false)를 예시 사용자보다 우선 정렬한다.
List<MatchResult> computeMatches(
  List<String> myArtists, {
  List<SampleUser>? candidates,
}) {
  final mine = myArtists.map(_norm).where((s) => s.isNotEmpty).toSet();
  final source = candidates ?? sampleUsers;
  final results = <MatchResult>[];

  for (final user in source) {
    final theirs = user.artists.map(_norm).toSet();
    final inter = mine.intersection(theirs);
    final union = mine.union(theirs);
    final score = union.isEmpty ? 0.0 : inter.length / union.length;
    final common = user.artists.where((a) => inter.contains(_norm(a))).toList();
    results.add(MatchResult(user: user, common: common, score: score));
  }

  results.sort((a, b) {
    if (a.user.isSample != b.user.isSample) {
      return a.user.isSample ? 1 : -1;
    }
    return b.score.compareTo(a.score);
  });
  return results;
}