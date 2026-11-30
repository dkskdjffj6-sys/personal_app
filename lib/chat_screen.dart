// [🎯 Effective Dart] 적용: const 생성자, DTO 클래스 분리, /// 문서 주석, 불변 모델, 위젯 분리
import 'dart:async';

import 'package:flutter/material.dart';

import 'matching.dart';

/// 채팅 메시지 정보 모델.
///
/// 발신자, 텍스트 본문, 생성 시각 및 예시 응답 여부를 보관합니다.
class ChatMessage {
  final String id;
  final String text;
  final bool isMine;
  final bool isSample;
  final DateTime sentAt;

  const ChatMessage({
    required this.id,
    required this.text,
    required this.isMine,
    required this.sentAt,
    this.isSample = false,
  });
}

/// [MatchResult] 대상 사용자와의 일대일 채팅 화면.
///
/// 공통 아티스트 기반 추천 대화 시작 칩과 상대방 취향 맞춤형 가상 응답을 제공합니다.
class ChatScreen extends StatefulWidget {
  final MatchResult match;

  const ChatScreen({super.key, required this.match});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<ChatMessage> _messages = [];

  Timer? _replyTimer;
  bool _isReplying = false;

  @override
  void dispose() {
    _replyTimer?.cancel();
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  void _sendMessage([String? presetText]) {
    final text = (presetText ?? _controller.text).trim();
    if (text.isEmpty) return;

    final now = DateTime.now();
    final myMessage = ChatMessage(
      id: 'msg_${now.microsecondsSinceEpoch}',
      text: text,
      isMine: true,
      sentAt: now,
    );

    setState(() {
      _messages.add(myMessage);
      if (presetText == null) {
        _controller.clear();
      }
      _isReplying = true;
    });
    _scrollToBottom();

    _scheduleSampleReply(text);
  }

  void _scheduleSampleReply(String sentText) {
    _replyTimer?.cancel();
    _replyTimer = Timer(const Duration(milliseconds: 900), () {
      if (!mounted) return;

      final replyText = _generatePersonaReply(sentText);
      final now = DateTime.now();
      final replyMessage = ChatMessage(
        id: 'reply_${now.microsecondsSinceEpoch}',
        text: replyText,
        isMine: false,
        sentAt: now,
        isSample: true,
      );

      setState(() {
        _messages.add(replyMessage);
        _isReplying = false;
      });
      _scrollToBottom();
    });
  }

  String _generatePersonaReply(String userMessage) {
    final match = widget.match;
    final common = match.common;
    final partnerArtists = match.user.artists;

    if (common.isNotEmpty && userMessage.contains(common.first)) {
      return '[예시 응답] 맞아요! ${common.first} 노래 정말 자주 들어요. 취향이 통하네요 🎵';
    }
    if (partnerArtists.isNotEmpty) {
      return '[예시 응답] 저는 요즘 ${partnerArtists.first} 노래에 푹 빠져 있어요! 들어보셨나요?';
    }
    return '[예시 응답] 반갑습니다! 음악 취향 이야기 나누는 거 정말 좋아해요 :)';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = widget.match.user;
    final matchRate = (widget.match.score * 100).round();

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              user.name,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            Text(
              '취향 유사도 $matchRate% · 가상 대화 모드',
              style: TextStyle(fontSize: 11, color: theme.colorScheme.primary),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: Colors.amber.withAlpha(35),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: const [
                Icon(Icons.info_outline, size: 16, color: Colors.amber),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '서버 연결 전 프로토타입입니다. 메시지는 기기에만 보관됩니다.',
                    style: TextStyle(color: Colors.amber, fontSize: 11),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _messages.isEmpty
                ? _ChatEmptyStarterView(
                    match: widget.match,
                    onSelectStarter: (text) => _sendMessage(text),
                  )
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    itemCount: _messages.length,
                    itemBuilder: (context, i) =>
                        _ChatBubbleItem(message: _messages[i]),
                  ),
          ),
          if (_isReplying)
            Padding(
              padding: const EdgeInsets.only(left: 16, bottom: 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '${user.name} 님이 작성 중...',
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ),
            ),
          SafeArea(
            top: false,
            child: _ChatInputBar(
              controller: _controller,
              onSend: () => _sendMessage(),
            ),
          ),
        ],
      ),
    );
  }
}

/// 대화 시작 전 공통 아티스트 추천 칩을 띄워주는 위젯.
class _ChatEmptyStarterView extends StatelessWidget {
  final MatchResult match;
  final ValueChanged<String> onSelectStarter;

  const _ChatEmptyStarterView({
    required this.match,
    required this.onSelectStarter,
  });

  @override
  Widget build(BuildContext context) {
    final common = match.common;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.forum_outlined, size: 48, color: Colors.grey),
            const SizedBox(height: 12),
            const Text(
              '공통 아티스트로 첫 대화를 시작해 보세요!',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            const SizedBox(height: 8),
            const Text(
              '취향 추천 키워드를 누르면 바로 메시지가 전송됩니다.',
              style: TextStyle(color: Colors.grey, fontSize: 12),
            ),
            const SizedBox(height: 16),
            if (common.isNotEmpty)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: common.map((artist) {
                  final prompt = '$artist 노래 중에서 어떤 곡 가장 좋아하세요?';
                  return ActionChip(
                    avatar: const Icon(Icons.music_note, size: 16),
                    label: Text(artist),
                    onPressed: () => onSelectStarter(prompt),
                  );
                }).toList(),
              )
            else
              const Text(
                '공통 아티스트가 없어 일반 인사말로 대화를 시작해보세요.',
                style: TextStyle(color: Colors.grey, fontSize: 12),
              ),
          ],
        ),
      ),
    );
  }
}

/// 개별 채팅 말풍선 아이템 위젯.
class _ChatBubbleItem extends StatelessWidget {
  final ChatMessage message;

  const _ChatBubbleItem({required this.message});

  String _formatTime(DateTime time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isMine = message.isMine;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: isMine
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (isMine) ...[
            Text(
              _formatTime(message.sentAt),
              style: const TextStyle(fontSize: 10, color: Colors.grey),
            ),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.72,
              ),
              decoration: BoxDecoration(
                color: isMine
                    ? theme.colorScheme.primaryContainer
                    : Colors.grey.shade800,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(14),
                  topRight: const Radius.circular(14),
                  bottomLeft: Radius.circular(isMine ? 14 : 2),
                  bottomRight: Radius.circular(isMine ? 2 : 14),
                ),
              ),
              child: Column(
                crossAxisAlignment: isMine
                    ? CrossAxisAlignment.end
                    : CrossAxisAlignment.start,
                children: [
                  Text(
                    message.text,
                    style: TextStyle(
                      color: isMine
                          ? theme.colorScheme.onPrimaryContainer
                          : Colors.white,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (!isMine) ...[
            const SizedBox(width: 4),
            Text(
              _formatTime(message.sentAt),
              style: const TextStyle(fontSize: 10, color: Colors.grey),
            ),
          ],
        ],
      ),
    );
  }
}

/// 메시지 입력창 및 전송 버튼 바 위젯.
class _ChatInputBar extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onSend;

  const _ChatInputBar({required this.controller, required this.onSend});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => onSend(),
              decoration: const InputDecoration(
                hintText: '음악 이야기나 좋아하는 곡을 남겨보세요',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(24)),
                ),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                isDense: true,
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            onPressed: onSend,
            icon: const Icon(Icons.send_rounded),
          ),
        ],
      ),
    );
  }
}
