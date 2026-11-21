import 'dart:async';

import 'package:flutter/material.dart';

import 'matching.dart';

// true면 메시지를 보낸 뒤 "[예시 응답]" 표시가 붙은 고정 문구가 돌아옵니다.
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

  const ChatScreen({super.key, required this.match});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scroll = ScrollController();
  final List<ChatMessage> _messages = [];
  Timer? _replyTimer;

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

  void _send() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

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
      appBar: AppBar(title: Text('${widget.match.user.name}와 대화 (예시)')),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: Colors.amber.withAlpha(40),
            padding: const EdgeInsets.all(8),
            child: const Text(
              '서버 연동 전: 메시지는 이 화면에만 표시되고 전송·저장되지 않아요. '
              '상대는 예시 사용자예요.',
              style: TextStyle(color: Colors.amber, fontSize: 12),
            ),
          ),
          Expanded(
            child: _messages.isEmpty
                ? _buildEmpty(starter)
                : ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.all(12),
                    itemCount: _messages.length,
                    itemBuilder: (context, i) => _bubble(_messages[i]),
                  ),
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