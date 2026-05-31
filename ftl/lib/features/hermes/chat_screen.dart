import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/chat_message.dart';
import '../../providers/hermes_provider.dart';
import '../../services/hermes_chat_service.dart';

class ChatScreen extends ConsumerStatefulWidget {
  final String sessionId;
  const ChatScreen({super.key, required this.sessionId});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  bool _sending = false;
  String? _streamingText;

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _sending) return;

    final repo = ref.read(hermesRepositoryProvider);
    final chatService = ref.read(hermesChatServiceProvider);
    if (repo == null) return;

    _controller.clear();
    setState(() {
      _sending = true;
      _streamingText = null;
    });

    await repo.addMessage(
      sessionId: widget.sessionId,
      role: 'user',
      content: text,
    );
    _scrollToBottom();

    final sessions = ref.read(chatSessionsProvider).asData?.value ?? [];
    final session = sessions
        .where((s) => s.id == widget.sessionId)
        .firstOrNull;
    final hermesSessionId = session?.hermesSessionId;

    setState(() => _streamingText = '');

    final result = await chatService.sendMessage(
      message: text,
      hermesSessionId:
          hermesSessionId != null && hermesSessionId.isNotEmpty
              ? hermesSessionId
              : null,
    );

    if (result.hermesSessionId != null &&
        result.hermesSessionId!.isNotEmpty &&
        (hermesSessionId == null || hermesSessionId.isEmpty)) {
      await repo.updateHermesSessionId(
          widget.sessionId, result.hermesSessionId!);
    }

    await repo.addMessage(
      sessionId: widget.sessionId,
      role: 'assistant',
      content: result.response,
    );

    if (session?.title == 'New chat' && text.length > 2) {
      final title =
          text.length > 40 ? '${text.substring(0, 40)}...' : text;
      await repo.updateSessionTitle(widget.sessionId, title);
    }

    if (mounted) {
      setState(() {
        _sending = false;
        _streamingText = null;
      });
      _scrollToBottom();
    }
  }

  @override
  Widget build(BuildContext context) {
    final messagesAsync = ref.watch(chatMessagesProvider(widget.sessionId));
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    ref.listen(chatMessagesProvider(widget.sessionId), (_, __) {
      _scrollToBottom();
    });

    return Scaffold(
      appBar: AppBar(title: const Text('Chat')),
      body: Column(
        children: [
          Expanded(
            child: messagesAsync.when(
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (messages) {
                final items = <_ChatItem>[
                  ...messages.map((m) => _ChatItem(message: m)),
                  if (_streamingText != null)
                    _ChatItem(
                      message: ChatMessage(
                        id: '_streaming',
                        role: 'assistant',
                        content: _streamingText!,
                        createdAt: DateTime.now(),
                      ),
                      isStreaming: true,
                    ),
                ];
                if (items.isEmpty) {
                  return Center(
                    child: Text(
                      'Send a message to start.',
                      style: tt.bodyMedium
                          ?.copyWith(color: cs.onSurfaceVariant),
                    ),
                  );
                }
                return ListView.builder(
                  controller: _scrollController,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  itemCount: items.length,
                  itemBuilder: (_, i) =>
                      _MessageBubble(item: items[i]),
                );
              },
            ),
          ),
          _InputBar(
            controller: _controller,
            sending: _sending,
            onSend: _send,
          ),
        ],
      ),
    );
  }
}

class _ChatItem {
  final ChatMessage message;
  final bool isStreaming;
  const _ChatItem({required this.message, this.isStreaming = false});
}

class _MessageBubble extends StatelessWidget {
  final _ChatItem item;
  const _MessageBubble({required this.item});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final isUser = item.message.isUser;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser) ...[
            CircleAvatar(
              radius: 14,
              backgroundColor: cs.primary.withValues(alpha: 0.12),
              child: Icon(Icons.auto_awesome, size: 14, color: cs.primary),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: GestureDetector(
              onLongPress: () {
                Clipboard.setData(
                    ClipboardData(text: item.message.content));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Copied')),
                );
              },
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: isUser
                      ? cs.primary
                      : cs.surface,
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(18),
                    topRight: const Radius.circular(18),
                    bottomLeft: Radius.circular(isUser ? 18 : 4),
                    bottomRight: Radius.circular(isUser ? 4 : 18),
                  ),
                  border: isUser
                      ? null
                      : Border.all(color: cs.outline),
                ),
                child: isUser
                    ? Text(
                        item.message.content,
                        style: tt.bodyMedium
                            ?.copyWith(color: cs.onPrimary),
                      )
                    : item.isStreaming && item.message.content.isEmpty
                        ? SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: cs.primary,
                            ),
                          )
                        : MarkdownBody(
                            data: item.message.content,
                            selectable: true,
                          ),
              ),
            ),
          ),
          if (isUser) const SizedBox(width: 8),
        ],
      ),
    );
  }
}

class _InputBar extends StatelessWidget {
  final TextEditingController controller;
  final bool sending;
  final VoidCallback onSend;
  const _InputBar({
    required this.controller,
    required this.sending,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: EdgeInsets.only(
        left: 16,
        right: 8,
        top: 8,
        bottom: MediaQuery.of(context).viewInsets.bottom + 8,
      ),
      decoration: BoxDecoration(
        color: cs.surface,
        border: Border(top: BorderSide(color: cs.outline)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              minLines: 1,
              maxLines: 5,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => onSend(),
              decoration: InputDecoration(
                hintText: 'Message Hermes...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 10),
              ),
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            onPressed: sending ? null : onSend,
            icon: sending
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2, color: cs.primary),
                  )
                : Icon(Icons.send, color: cs.primary),
          ),
        ],
      ),
    );
  }
}
