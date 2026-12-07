import 'package:flutter_test/flutter_test.dart';
import 'package:personal_app/matching.dart';
import 'package:personal_app/playlist_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

// [🎯 Effective Dart] 적용: const 생성자, 로컬 타입 추론
void main() {
  group('PlaylistStore', () {
    test('내 Spotify 플레이리스트 등록과 새 폴더 생성, 곡 저장·중복 방지·삭제가 동작한다', () {
      final store = PlaylistStore();
      store.setMySpotifyPlaylists([
        {'id': 'sp1', 'name': '팝'},
      ]);

      expect(store.folders, hasLength(1));
      expect(store.folders.first.name, '팝');
      expect(store.folders.first.isSpotifyPlaylist, isTrue);

      final custom = store.createFolder('새벽 감성');
      expect(store.folders, hasLength(2));
      expect(custom.isSpotifyPlaylist, isFalse);

      const track1 = SampleTrack('예시 곡 1', 'YOASOBI');
      const track2 = SampleTrack('예시 곡 2', 'Ado');

      final first = store.saveTracksToFolder(
        folderId: custom.id,
        ownerName: '예시 사용자 A',
        playlistName: '출근길 J-POP',
        tracks: const [track1],
      );
      final second = store.saveTracksToFolder(
        folderId: custom.id,
        ownerName: '예시 사용자 A',
        playlistName: '출근길 J-POP',
        tracks: const [track1, track2],
      );

      expect(first, [track1]);
      expect(second, [track2]);
      expect(store.savedTracks, hasLength(2));
      expect(store.nonEmptyFolders, hasLength(1));
      expect(store.isTrackSaved('예시 사용자 A', '출근길 J-POP', track1), isTrue);
      expect(store.savedCountInPlaylist('예시 사용자 A', '출근길 J-POP'), 2);

      final toRemoveId = store.nonEmptyFolders.first.tracks.first.id;
      store.removeTrackFromFolder(custom.id, toRemoveId);
      expect(store.savedTracks, hasLength(1));

      store.clear();
      expect(store.folders, isEmpty);
      expect(store.savedTracks, isEmpty);
    });

    test('SharedPreferences에 저장된 폴더와 곡을 새 인스턴스에서 복원한다', () async {
      SharedPreferences.setMockInitialValues({});

      final store = PlaylistStore();
      store.setMySpotifyPlaylists([
        {'id': 'sp1', 'name': '내 드라이브'},
      ]);
      final custom = store.createFolder('보관함');

      const track1 = SampleTrack('밤을 달리다', 'YOASOBI');
      const track2 = SampleTrack('신시대', 'Ado');

      store.saveTracksToFolder(
        folderId: 'spotify:sp1',
        ownerName: '예시 사용자 A',
        playlistName: '출근길 J-POP',
        tracks: const [track1],
      );
      store.saveTracksToFolder(
        folderId: custom.id,
        ownerName: '예시 사용자 B',
        playlistName: '새벽 감성',
        tracks: const [track2],
      );

      // unawaited(_persist()) 완료 대기
      await Future<void>.delayed(Duration.zero);

      final restored = PlaylistStore();
      await restored.load();

      expect(restored.folders, hasLength(2));
      expect(restored.savedTracks, hasLength(2));
      expect(restored.isTrackSaved('예시 사용자 A', '출근길 J-POP', track1), isTrue);
      expect(restored.isTrackSaved('예시 사용자 B', '새벽 감성', track2), isTrue);

      // 재로그인 후 Spotify 플레이리스트를 다시 등록해도 기존 저장 곡이 유지된다.
      restored.setMySpotifyPlaylists([
        {'id': 'sp1', 'name': '내 드라이브'},
      ]);
      expect(restored.isTrackSaved('예시 사용자 A', '출근길 J-POP', track1), isTrue);
      expect(restored.folders, hasLength(2));
    });
  });
}
