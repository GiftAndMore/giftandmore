import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:gifts_and_more/models/models.dart';
import 'package:gifts_and_more/providers/auth_provider.dart';
import 'package:gifts_and_more/services/formatters.dart';
import 'package:gifts_and_more/services/mock_store.dart';
import 'package:gifts_and_more/services/supabase_service.dart';

class AssistantChatDetailScreen extends StatefulWidget {
  final String id;

  const AssistantChatDetailScreen({super.key, required this.id});

  @override
  State<AssistantChatDetailScreen> createState() =>
      _AssistantChatDetailScreenState();
}

class _AssistantChatDetailScreenState extends State<AssistantChatDetailScreen> {
  final _inputCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  ConversationModel? _conv;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final isDemo = context.read<AuthProvider>().isDemoSession;
    final c = (!isDemo && SupabaseService.isReady)
        ? await SupabaseService.fetchConversationById(widget.id)
        : await MockStore.instance.getConversation(widget.id);
    if (!mounted) return;
    setState(() => _conv = c);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.jumpTo(_scrollCtrl.position.maxScrollExtent);
      }
    });
  }

  Future<void> _send() async {
    final text = _inputCtrl.text.trim();
    if (text.isEmpty || _conv == null) return;
    _inputCtrl.clear();
    final auth = context.read<AuthProvider>();
    if (!auth.isDemoSession && SupabaseService.isReady) {
      await SupabaseService.sendConversationMessage(
        conversationId: _conv!.id,
        content: text,
        senderType: 'assistant',
      );
    } else {
      final senderId = auth.currentUser?.id ?? 'assistant';
      await MockStore.instance.addMessage(_conv!.id, text, senderId);
    }
    await _load();
  }

  Future<void> _resolve() async {
    if (_conv == null) return;
    final isDemo = context.read<AuthProvider>().isDemoSession;
    if (!isDemo && SupabaseService.isReady) {
      await SupabaseService.resolveConversation(_conv!.id);
    } else {
      await MockStore.instance.updateConversation(
        _conv!.id,
        (c) => c.copyWith(status: 'resolved'),
      );
    }
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final myId = context.watch<AuthProvider>().currentUser?.id ?? 'assistant';
    final conv = _conv;

    final initials = (conv?.userName ?? 'U').length >= 2
        ? conv!.userName.substring(0, 2).toUpperCase()
        : 'U';

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        title: Row(
          children: [
            CircleAvatar(radius: 18, child: Text(initials)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    conv?.userName ?? 'Chat',
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    conv?.status == 'resolved' ? 'Resolved' : 'Order Support',
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: scheme.outline),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          if (conv != null && conv.status != 'resolved')
            IconButton(
              icon: Icon(Icons.check_circle_outline, color: scheme.primary),
              onPressed: _resolve,
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollCtrl,
              padding: const EdgeInsets.all(16),
              itemCount: conv?.messages.length ?? 0,
              itemBuilder: (_, i) {
                final m = conv!.messages[i];
                final isMe = m.senderId == myId || m.senderId == 'admin';
                return Align(
                  alignment:
                      isMe ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    padding: const EdgeInsets.all(12),
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.sizeOf(context).width * 0.78,
                    ),
                    decoration: BoxDecoration(
                      color: isMe
                          ? scheme.primary
                          : scheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(16),
                        topRight: const Radius.circular(16),
                        bottomLeft: Radius.circular(isMe ? 16 : 0),
                        bottomRight: Radius.circular(isMe ? 0 : 16),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          m.text,
                          style: TextStyle(
                            color: isMe ? Colors.white : scheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          formatTime(m.createdAt),
                          style: TextStyle(
                            fontSize: 10,
                            color: isMe ? Colors.white70 : scheme.outline,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          Container(
            padding: EdgeInsets.fromLTRB(
              12,
              10,
              12,
              10 + MediaQuery.paddingOf(context).bottom,
            ),
            color: scheme.surface,
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _inputCtrl,
                    enabled: conv?.status != 'resolved',
                    maxLines: 3,
                    minLines: 1,
                    decoration: InputDecoration(
                      hintText: 'Type a message...',
                      filled: true,
                      fillColor: scheme.surfaceContainerHighest,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: conv?.status == 'resolved' ? null : _send,
                  icon: const Icon(Icons.send),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
