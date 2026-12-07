import 'package:flutter/material.dart';

import 'matching.dart';
import 'playlist_store.dart';
import 'track_preview_bar.dart';

class PlaylistDetailScreen extends StatefulWidget {
  final SamplePlaylist playlist;
  final String ownerName;
  final List<String> commonArtists;
  final PlaylistStore? store;
  final bool isSample;

  const PlaylistDetailScreen({
    super.key,
    required this.playlist,
    required this.ownerName,
    required this.commonArtists,
    this.store,
    this.isSample = true,
  });

  @override
  State<PlaylistDetailScreen> createState() => _PlaylistDetailScreenState();
}

class _PlaylistDetailScreenState extends State<PlaylistDetailScreen> {
  final Set<int> _selectedIndices = {};
  final TrackPreviewController _preview = TrackPreviewController();
  String? _lastSavedBanner;

  @override
  void dispose() {
    _preview.dispose();
    super.dispose();
  }

  bool _isCommon(String artist) {
    final a = artist.trim().toLowerCase();
    return widget.commonArtists.any((c) => c.trim().toLowerCase() == a);
  }

  void _toggleSelection(int index) {
    setState(() {
      if (_selectedIndices.contains(index)) {
        _selectedIndices.remove(index);
      } else {
        _selectedIndices.add(index);
      }
    });
  }

  void _toggleSelectAll() {
    final total = widget.playlist.tracks.length;
    setState(() {
      if (_selectedIndices.length == total && total > 0) {
        _selectedIndices.clear();
      } else {
        _selectedIndices
          ..clear()
          ..addAll(List.generate(total, (i) => i));
      }
    });
  }

  void _saveToFolder({
    required PlaylistStore targetStore,
    required SavedFolder folder,
    required List<SampleTrack> toSave,
  }) {
    final added = targetStore.saveTracksToFolder(
      folderId: folder.id,
      ownerName: widget.ownerName,
      playlistName: widget.playlist.name,
      tracks: toSave,
    );

    if (added.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text("'${folder.name}'에 선택한 곡이 이미 저장되어 있어요."),
          ),
        );
      return;
    }

    final summary = added.length == 1
        ? "'${added.first.title}'"
        : "'${added.first.title}' 등 ${added.length}곡";

    setState(() {
      _selectedIndices.clear();
      _lastSavedBanner =
          "'${folder.name}'에 $summary이(가) 저장되었어요. 홈 화면의 \"내가 저장한 플레이리스트\"에서 확인할 수 있어요.";
    });

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text("'${folder.name}'에 $summary을(를) 저장했어요."),
        ),
      );
  }

  Future<void> _showCreateFolderDialog(
    PlaylistStore targetStore,
    List<SampleTrack> toSave,
  ) async {
    final createdName = await showDialog<String>(
      context: context,
      builder: (_) => const _CreateFolderDialog(),
    );

    if (createdName == null || createdName.isEmpty || !mounted) return;
    final folder = targetStore.createFolder(createdName);
    _saveToFolder(targetStore: targetStore, folder: folder, toSave: toSave);
  }

  Future<void> _openSaveDestinationSheet(PlaylistStore targetStore) async {
    final tracks = widget.playlist.tracks;
    final sorted = _selectedIndices.toList()..sort();
    final toSave = sorted
        .where((i) => i >= 0 && i < tracks.length)
        .map((i) => tracks[i])
        .toList();
    if (toSave.isEmpty) return;

    await showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        final folders = targetStore.folders;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '선택한 ${toSave.length}곡을 어디에 저장할까요?',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.tonalIcon(
                  onPressed: () async {
                    Navigator.pop(sheetContext);
                    await _showCreateFolderDialog(targetStore, toSave);
                  },
                  icon: const Icon(Icons.create_new_folder_outlined),
                  label: const Text('새 플레이리스트 폴더 만들기'),
                ),
                const SizedBox(height: 16),
                const Text(
                  '기존 내 플레이리스트에 추가',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 8),
                if (folders.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      '아직 선택할 플레이리스트가 없어요. 위 버튼으로 새 폴더를 만들어 보세요.',
                      style: TextStyle(color: Colors.grey),
                    ),
                  )
                else
                  Flexible(
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: folders.length,
                      itemBuilder: (context, i) {
                        final folder = folders[i];
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            folder.isSpotifyPlaylist
                                ? Icons.queue_music
                                : Icons.folder_outlined,
                            color: const Color(0xFF1DB954),
                          ),
                          title: Text(folder.name),
                          subtitle: Text(
                            '${folder.isSpotifyPlaylist ? '내 Spotify 플레이리스트' : '내가 만든 폴더'} · ${folder.tracks.length}곡',
                          ),
                          onTap: () {
                            Navigator.pop(sheetContext);
                            _saveToFolder(
                              targetStore: targetStore,
                              folder: folder,
                              toSave: toSave,
                            );
                          },
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeStore = widget.store ?? PlaylistStore.instance;
    final commonCount =
        widget.playlist.tracks.where((t) => _isCommon(t.artist)).length;

    return ListenableBuilder(
      listenable: Listenable.merge([activeStore, _preview]),
      builder: (context, _) {
        final tracks = widget.playlist.tracks;
        final allSelected =
            tracks.isNotEmpty && _selectedIndices.length == tracks.length;

        return Scaffold(
          appBar: AppBar(title: Text(widget.playlist.name)),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                widget.isSample
                    ? '예시 데이터입니다. 실제 사용자의 플레이리스트가 아니며 곡 제목도 가짜입니다.'
                    : '실제 사용자의 Spotify 플레이리스트입니다. (미리듣기는 30초 UI 시뮬레이션)',
                style: TextStyle(
                  color: widget.isSample ? Colors.amber : const Color(0xFF1DB954),
                ),
              ),
              if (_lastSavedBanner != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1DB954).withAlpha(35),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFF1DB954)),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.check_circle,
                        color: Color(0xFF1DB954),
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _lastSavedBanner!,
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Text(
                widget.playlist.name,
                style:
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                '${widget.ownerName} · ${tracks.length}곡 중 '
                '내 아티스트와 겹치는 곡 $commonCount곡',
                style: const TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      '저장할 곡을 여러 개 선택하거나 재생 버튼으로 미리 들어보세요.',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ),
                  if (tracks.isNotEmpty)
                    TextButton(
                      onPressed: _toggleSelectAll,
                      child: Text(allSelected ? '선택 해제' : '전체 선택'),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              if (tracks.isEmpty)
                const Text('곡이 없어요.')
              else
                ...List.generate(tracks.length, (i) {
                  final t = tracks[i];
                  final common = _isCommon(t.artist);
                  final isSaved = activeStore.isTrackSaved(
                    widget.ownerName,
                    widget.playlist.name,
                    t,
                  );
                  final isSelected = _selectedIndices.contains(i);
                  final isPlaying = _preview.isTrackPlaying(t);

                  return ListTile(
                    selected: isSelected,
                    selectedTileColor: const Color(0xFF1DB954).withAlpha(30),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                    leading: Icon(
                      isSelected
                          ? Icons.check_box
                          : Icons.check_box_outline_blank,
                      color: isSelected
                          ? const Color(0xFF1DB954)
                          : Colors.grey,
                    ),
                    title: Text(t.title),
                    subtitle: Text(isSaved ? '${t.artist} · 저장됨' : t.artist),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (common)
                          const Padding(
                            padding: EdgeInsets.only(right: 4),
                            child: Chip(
                              label: Text('공통', style: TextStyle(fontSize: 12)),
                              visualDensity: VisualDensity.compact,
                            ),
                          ),
                        IconButton(
                          tooltip: isPlaying ? '일시정지' : '예시 곡 듣기',
                          icon: Icon(
                            isPlaying
                                ? Icons.pause_circle_filled
                                : Icons.play_circle_outline,
                            color: isPlaying ? const Color(0xFF1DB954) : null,
                          ),
                          onPressed: () => _preview.toggleTrack(t),
                        ),
                      ],
                    ),
                    onTap: () => _toggleSelection(i),
                  );
                }),
            ],
          ),
          bottomNavigationBar: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TrackPreviewBar(controller: _preview),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: SizedBox(
                    width: double.infinity,
                    child: _selectedIndices.isEmpty
                        ? const OutlinedButton(
                            onPressed: null,
                            child: Text('저장할 곡을 선택해 주세요'),
                          )
                        : FilledButton.icon(
                            onPressed: () =>
                                _openSaveDestinationSheet(activeStore),
                            icon: const Icon(Icons.playlist_add),
                            label: Text(
                              '선택한 곡 저장 (${_selectedIndices.length}곡)',
                            ),
                          ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CreateFolderDialog extends StatefulWidget {
  const _CreateFolderDialog();

  @override
  State<_CreateFolderDialog> createState() => _CreateFolderDialogState();
}

class _CreateFolderDialogState extends State<_CreateFolderDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final trimmed = _controller.text.trim();
    if (trimmed.isEmpty) return;
    Navigator.pop(context, trimmed);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('새 플레이리스트 폴더 만들기'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: const InputDecoration(
          hintText: '예: 새벽 감성 모음',
          border: OutlineInputBorder(),
        ),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('취소'),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text('만들고 저장'),
        ),
      ],
    );
  }
}
