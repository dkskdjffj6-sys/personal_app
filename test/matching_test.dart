import 'package:flutter_test/flutter_test.dart';
import 'package:personal_app/matching.dart';

void main() {
  group('computeMatches', () {
    test('내 아티스트가 비어 있으면 모든 예시 사용자의 유사도가 0이다', () {
      final results = computeMatches(const ['', '   ']);

      expect(results, hasLength(sampleUsers.length));
      for (final r in results) {
        expect(r.score, 0.0);
        expect(r.common, isEmpty);
      }
    });

    test('대소문자와 앞뒤 공백을 무시하고 Jaccard 유사도와 내림차순 정렬을 계산한다', () {
      // 예시 사용자 A: ['ヨルシカ', 'tayori', 'YOASOBI', 'Ado', 'Eve'] (5명)
      // 내 목록(정규화 후): {'yoasobi', 'ado'} (2명) -> 교집합 2, 합집합 5 -> 0.4
      final results = computeMatches(const ['  yoasobi ', 'ADO', 'ado']);

      expect(results.first.user.name, '예시 사용자 A');
      expect(results.first.common, ['YOASOBI', 'Ado']);
      expect(results.first.score, closeTo(2 / 5, 1e-9));

      for (var i = 0; i < results.length - 1; i++) {
        expect(
          results[i].score,
          greaterThanOrEqualTo(results[i + 1].score),
        );
      }
    });

    test('겹치는 아티스트가 전혀 없으면 공통 목록이 비어 있고 점수는 0이다', () {
      final results = computeMatches(const ['Unknown Artist']);

      for (final r in results) {
        expect(r.common, isEmpty);
        expect(r.score, 0.0);
      }
    });

    test('실제 사용자(isSample: false)는 유사도가 낮더라도 예시 사용자보다 먼저 정렬된다', () {
      const realUser = SampleUser(
        id: 'real_1',
        name: '실제 친구',
        artists: ['Other'],
        playlists: [],
        isSample: false,
      );
      final results = computeMatches(
        const ['YOASOBI', 'Ado'],
        candidates: [sampleUsers.first, realUser],
      );

      expect(results.first.user.name, '실제 친구');
      expect(results.first.user.isSample, isFalse);
      expect(results.last.user.isSample, isTrue);
    });
  });
}
