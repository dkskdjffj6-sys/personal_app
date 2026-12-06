import 'dart:async';

import 'package:flutter/material.dart';

import 'matching.dart';
import 'supabase_repository.dart';

// true면 예시 사용자와의 대화에서 "[예시 응답]" 표시가 붙은 고정 문구가 돌아옵니다.
// 실제 상대의 응답이 아닙니다. 끄려면 false로 바꾸세요.
const bool showSampleReply = true;

class ChatMessage {
  final String text;
  final bool mine;
  final bool sample;

  const ChatMessage({
    required this.text,
    required this.mine,
    this.sample = false,
  });
}

class ChatScreen extends StatefulWidget {
  final MatchResult match;
  final String? mySpotifyId;
  final SupabaseRepository? repository;

  const ChatScreen({
    super.key,
    required this.match,
    this.mySpotifyId,
    this.repository,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scroll = ScrollController();
  final List<ChatMessage> _messages = [];
  Timer? _replyTimer;
  String? _roomId;
  Future<void>? _roomReady;

  bool get _isRealtime =>
      !widget.match.user.isSample &&
      widget.mySpotifyId != null &&
      widget.mySpotifyId!.isNotEmpty &&
      (widget.match.user.id?.isNotEmpty ?? false) &&
      widget.repository != null;

  @override
  void initState() {
    super.initState();
    if (_isRealtime) {
      _roomId = SupabaseRepository.roomIdFor(
        widget.mySpotifyId!,
        widget.match.user.id!,
      );
      _roomReady = widget.repository!.ensureChatRoom(
        widget.mySpotifyId!,
        widget.match.user.id!,
      );
    }
  }

  @override
  void dispose() {
    _replyTimer?.cancel();
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    if (_isRealtime) {
      _controller.clear();
      try {
        await _roomReady;
        await widget.repository!.sendMessage(
          roomId: _roomId!,
          senderId: widget.mySpotifyId!,
          text: text,
        );
        _scrollToEnd();
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(content: Text('메시지 전송에 실패했어요: $e')),
          );
      }
      return;
    }

    setState(() => _messages.add(ChatMessage(text: text, mine: true)));
    _controller.clear();
    _scrollToEnd();

    if (showSampleReply) {
      _replyTimer?.cancel();
      _replyTimer = Timer(const Duration(milliseconds: 800), () {
        if (!mounted) return;
        setState(() {
          _messages.add(
            const ChatMessage(
              text: '[예시 응답] 저도 좋아해요!',
              mine: false,
              sample: true,
            ),
          );
        });
        _scrollToEnd();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final starter = widget.match.common.isEmpty
        ? null
        : '${widget.match.common.first} 좋아하세요?';

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isRealtime
              ? '${widget.match.user.name}와 대화'
              : '${widget.match.user.name}와 대화 (예시)',
        ),
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: _isRealtime
                ? const Color(0xFF1DB954).withAlpha(35)
                : Colors.amber.withAlpha(40),
            padding: const EdgeInsets.all(8),
            child: Text(
              _isRealtime
                  ? 'Supabase 실시간 채팅이 연결되었어요.'
                  : '서버 연동 전: 메시지는 이 화면에만 표시되고 전송·저장되지 않아요. '
                      '상대는 예시 사용자예요.',
              style: TextStyle(
                color: _isRealtime ? const Color(0xFF1DB954) : Colors.amber,
                fontSize: 12,
              ),
            ),
          ),
          Expanded(
            child: _isRealtime
                ? _buildRealtimeBody(starter)
                : _buildMessageList(_messages, starter),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: const InputDecoration(
                        hintText: '메시지를 입력하세요',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _send,
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRealtimeBody(String? starter) {
    return FutureBuilder<void>(
      future: _roomReady,
      builder: (context, roomSnap) {
        if (roomSnap.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                '채팅방을 준비하지 못했어요: ${roomSnap.error}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.redAccent),
              ),
            ),
          );
        }
        return StreamBuilder<List<RealtimeMessage>>(
          stream: widget.repository!.watchMessages(_roomId!),
          builder: (context, snap) {
            if (snap.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    '메시지를 불러오지 못했어요: ${snap.error}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.redAccent),
                  ),
                ),
              );
            }
            if (!snap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final items = snap.data!
                .map(
                  (m) => ChatMessage(
                    text: m.text,
                    mine: m.senderId == widget.mySpotifyId,
                  ),
                )
                .toList();
            return _buildMessageList(items, starter);
          },
        );
      },
    );
  }

  Widget _buildMessageList(List<ChatMessage> messages, String? starter) {
    if (messages.isEmpty) return _buildEmpty(starter);
    return ListView.builder(
      controller: _scroll,
      padding: const EdgeInsets.all(12),
      itemCount: messages.length,
      itemBuilder: (context, i) => _bubble(messages[i]),
    );
  }

  Widget _buildEmpty(String? starter) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('공통 아티스트로 대화를 시작해 보세요.'),
            const SizedBox(height: 12),
            if (starter != null)
              ActionChip(
                label: Text(starter),
                onPressed: () => setState(() => _controller.text = starter),
              )
            else
              const Text(
                '공통 아티스트가 없어서 시작 문구가 없어요.',
                style: TextStyle(color: Colors.grey),
              ),
          ],
        ),
      ),
    );
  }

  Widget _bubble(ChatMessage m) {
    final scheme = Theme.of(context).colorScheme;
    return Align(
      alignment: m.mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        decoration: BoxDecoration(
          color: m.mine ? scheme.primaryContainer : Colors.grey.shade800,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(m.text),
      ),
    );
  }
}
