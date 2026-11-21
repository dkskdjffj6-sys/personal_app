import 'package:flutter/material.dart';
import 'spotify_service.dart';
import 'match_detail.dart';
import 'matching.dart';

void main() {
  runApp(const PersonalApp());
}

class PersonalApp extends StatelessWidget {
  const PersonalApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Personal App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        colorSchemeSeed: const Color(0xFF1DB954),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}


class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final SpotifyService _spotify = SpotifyService();

  bool _loading = false;
  String? _error;
  Map<String, dynamic>? _me;
  List<dynamic> _playlists = [];
  List<dynamic> _artists = [];

  Future<void> _login() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await _spotify.login();
      final me = await _spotify.getMe();
      final playlists = await _spotify.getPlaylists();
      final artists = await _spotify.getTopArtists();
      setState(() {
        _me = me;
        _playlists = playlists;
        _artists = artists;
      });
    } catch (e) {
      setState(() => _error = '로그인 또는 데이터 불러오기에 실패했어요: $e');
    } finally {
      setState(() => _loading = false);
    }
  }

  void _logout() {
    _spotify.logout();
    setState(() {
      _me = null;
      _playlists = [];
      _artists = [];
      _error = null;
    });
  }

  String? _imageUrl(dynamic item) {
    final images = item['images'] as List<dynamic>?;
    if (images == null || images.isEmpty) return null;
    return images.first['url'] as String?;
  }

  @override
  Widget build(BuildContext context) {
    final loggedIn = _me != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('🎧 SpotiChat'),
        actions: [
          if (loggedIn)
            TextButton(onPressed: _logout, child: const Text('로그아웃')),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : loggedIn
              ? _buildContent()
              : _buildLogin(),
    );
  }

  Widget _buildLogin() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              '취향이 비슷한 사람과 플레이리스트로 이야기해요',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18),
            ),
            const SizedBox(height: 8),
            const Text(
              'Spotify로 로그인하면 내 플레이리스트와 자주 듣는 아티스트를 불러와요.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _login,
              child: const Text('Spotify로 로그인'),
            ),
            if (_error != null) ...[
              const SizedBox(height: 16),
              Text(_error!, style: const TextStyle(color: Colors.redAccent)),
            ],
          ],
        ),
      ),
    );
  }
  Widget _buildContent() {
    final profileImage = _imageUrl(_me);
    final myNames =
        _artists.map((a) => (a['name'] ?? '').toString()).toList();
    final matches = computeMatches(myNames);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            CircleAvatar(
              radius: 28,
              backgroundImage:
                  profileImage != null ? NetworkImage(profileImage) : null,
              child: profileImage == null ? const Icon(Icons.person) : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                '${_me!['display_name'] ?? '이름 없음'} 님, 안녕하세요',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        _sectionTitle('내 플레이리스트'),
        _horizontalList(_playlists, '플레이리스트가 없어요.', isPlaylist: true),
        _sectionTitle('내가 자주 듣는 아티스트'),
        _horizontalList(_artists, '아직 충분히 들은 기록이 없어요.'),
        _sectionTitle('취향이 비슷한 사람 (예시 사용자 · 실제 사용자 아님)'),
        ...matches.map(
          (m) => Card(
            child: ListTile(
              title: Text(m.user.name),
              subtitle: Text(
                m.common.isEmpty
                    ? '공통 아티스트 없음'
                    : '공통 아티스트 ${m.common.length}명: ${m.common.join(', ')}',
              ),
              trailing: Text(
                '${(m.score * 100).round()}%',
                style: const TextStyle(
                  color: Color(0xFF1DB954),
                  fontWeight: FontWeight.bold,
                ),
              ),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => MatchDetailScreen(match: m),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 8),
      child: Text(
        text,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _horizontalList(
    List<dynamic> items,
    String emptyMessage, {
    bool isPlaylist = false,
  }) {
    if (items.isEmpty) return Text(emptyMessage);
    return SizedBox(
      height: 190,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final item = items[index];
          final url = _imageUrl(item);
          String meta = '';
          if (isPlaylist) {
            final total = (item['items']?['total'] ?? item['tracks']?['total']);
            if (total != null) meta = '$total곡';
          } else {
            final genres = item['genres'] as List<dynamic>?;
            if (genres != null && genres.isNotEmpty) meta = '${genres.first}';
          }
          return SizedBox(
            width: 130,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: url != null
                      ? Image.network(url, width: 130, height: 130, fit: BoxFit.cover)
                      : Container(
                          width: 130,
                          height: 130,
                          color: Colors.grey.shade800,
                          child: const Icon(Icons.music_note),
                        ),
                ),
                const SizedBox(height: 6),
                Text(
                  item['name'] ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                if (meta.isNotEmpty)
                  Text(
                    meta,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}