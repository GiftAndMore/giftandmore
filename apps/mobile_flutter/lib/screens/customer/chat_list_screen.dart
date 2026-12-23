import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:gifts_and_more/models/models.dart';
import 'package:gifts_and_more/providers/auth_provider.dart';
import 'package:gifts_and_more/services/formatters.dart';
import 'package:gifts_and_more/services/mock_store.dart';
import 'package:gifts_and_more/services/supabase_service.dart';
import 'package:gifts_and_more/widgets/curved_header.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  List<ConversationModel> _conversations = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _fetchConversations();
  }

  String _currentUserId() {
    final supaUser = SupabaseService.client?.auth.currentUser;
    if (supaUser != null) return supaUser.id;
    return context.read<AuthProvider>().currentUser?.id ??
        '00000000-0000-0000-0000-000000000001';
  }

  String _currentUserName() {
    final supaUser = SupabaseService.client?.auth.currentUser;
    final metaName = supaUser?.userMetadata?['full_name']?.toString();
    if (metaName != null && metaName.isNotEmpty) return metaName;
    return context.read<AuthProvider>().currentUser?.fullName ?? 'Demo User';
  }

  Future<void> _fetchConversations() async {
    setState(() => _loading = true);
    final isDemo = context.read<AuthProvider>().isDemoSession;
    final userId = _currentUserId();
    final merged = <ConversationModel>[];

    final client = SupabaseService.client;
    if (!isDemo && client != null && client.auth.currentUser != null) {
      try {
        final data = await client
            .from('conversations')
            .select('*, messages(id, sender_id, sender_type, content, created_at)')
            .eq('user_id', userId)
            .order('updated_at', ascending: false);
        for (final row in data) {
          final map = Map<String, dynamic>.from(row);
          final msgs = ((map['messages'] as List?) ?? const [])
              .whereType<Map>()
              .map((e) => ChatMessageModel.fromJson(Map<String, dynamic>.from(e)))
              .toList()
            ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
          merged.add(
            ConversationModel(
              id: map['id']?.toString() ?? '',
              userId: map['user_id']?.toString() ?? userId,
              userName: _currentUserName(),
              title: map['title']?.toString(),
              assignedTo: map['assigned_assistant_id']?.toString(),
              status: map['status']?.toString() ?? 'open_bot',
              messages: msgs,
              lastMessageAt: msgs.isNotEmpty
                  ? msgs.last.createdAt
                  : (map['updated_at']?.toString() ??
                      map['created_at']?.toString() ??
                      DateTime.now().toIso8601String()),
              createdAt: map['created_at']?.toString(),
              relatedOrderId: map['order_id']?.toString(),
            ),
          );
        }
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        _conversations = merged;
        _loading = false;
      });
      return;
    }

    final mockList = await MockStore.instance.getConversations();
    for (final mc in mockList) {
      if (mc.userId == userId ||
          userId == '00000000-0000-0000-0000-000000000001') {
        if (!merged.any((c) => c.id == mc.id)) {
          merged.add(mc);
        }
      }
    }

    merged.sort((a, b) {
      final ad = DateTime.tryParse(a.lastMessageAt) ?? DateTime(1970);
      final bd = DateTime.tryParse(b.lastMessageAt) ?? DateTime(1970);
      return bd.compareTo(ad);
    });

    if (!mounted) return;
    setState(() {
      _conversations = merged;
      _loading = false;
    });
  }

  Future<void> _startNewChat() async {
    final isDemo = context.read<AuthProvider>().isDemoSession;
    final userId = _currentUserId();
    final userName = _currentUserName();
    final client = SupabaseService.client;

    if (!isDemo && client != null && client.auth.currentUser != null) {
      try {
        final conv = await client
            .from('conversations')
            .insert({
              'user_id': userId,
              'type': 'support',
              'title': 'Support Chat',
            })
            .select()
            .single();
        final convId = conv['id'].toString();
        await client.from('messages').insert({
          'conversation_id': convId,
          'sender_id': null,
          'content':
              'Hello! Welcome to our Support. How can we help you today? Please select an option below:',
          'sender_type': 'bot',
        });
        if (!mounted) return;
        await context.push(
            '/chat/room?conversationId=${Uri.encodeComponent(convId)}');
        _fetchConversations();
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Unable to start chat right now.')),
          );
        }
      }
      return;
    }

    final mockConv = await MockStore.instance.createConversation(
      userId: userId,
      userName: userName,
      title: 'Support Chat',
      status: 'unassigned',
    );
    await MockStore.instance.addMessage(
      mockConv.id,
      'Hello! Welcome to our Support. How can we help you today? Please select an option below:',
      '00000000-0000-0000-0000-000000000000',
    );
    if (!mounted) return;
    await context
        .push('/chat/room?conversationId=${Uri.encodeComponent(mockConv.id)}');
    _fetchConversations();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      body: Column(
        children: [
          CurvedHeader(
            radius: 20,
            padding: const EdgeInsets.fromLTRB(8, 10, 20, 14),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: () =>
                      context.canPop() ? context.pop() : context.go('/'),
                ),
                const Text(
                  'Support & Feedback',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 22,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _fetchConversations,
              child: _loading && _conversations.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : _conversations.isEmpty
                      ? ListView(
                          children: [
                            const SizedBox(height: 110),
                            Icon(Icons.speaker_notes_off_outlined,
                                size: 80, color: scheme.surfaceContainerHighest),
                            const SizedBox(height: 16),
                            Text(
                              'No messages yet',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.headlineSmall
                                  ?.copyWith(color: scheme.onSurfaceVariant),
                            ),
                            const SizedBox(height: 8),
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 40),
                              child: Text(
                                'Start a new support chat to get help from our team.',
                                textAlign: TextAlign.center,
                                style:
                                    TextStyle(color: scheme.onSurfaceVariant),
                              ),
                            ),
                            const SizedBox(height: 20),
                            Center(
                              child: FilledButton.icon(
                                onPressed: _startNewChat,
                                icon: const Icon(Icons.chat_outlined),
                                label: const Text('Start New Chat'),
                              ),
                            ),
                          ],
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                          itemCount: _conversations.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 14),
                          itemBuilder: (_, i) {
                            final item = _conversations[i];
                            return Card(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                                side: BorderSide(color: scheme.outlineVariant),
                              ),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(20),
                                onTap: () async {
                                  await context.push(
                                    '/chat/room?conversationId=${Uri.encodeComponent(item.id)}',
                                  );
                                  _fetchConversations();
                                },
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 24,
                                        backgroundColor:
                                            scheme.primaryContainer,
                                        child: Icon(
                                          Icons.chat_bubble_outline,
                                          color: scheme.onPrimaryContainer,
                                        ),
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    item.title?.isNotEmpty ==
                                                            true
                                                        ? item.title!
                                                        : 'Support Chat',
                                                    style: theme
                                                        .textTheme.titleMedium
                                                        ?.copyWith(
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                  ),
                                                ),
                                                Text(
                                                  formatDateShort(
                                                      item.lastMessageAt),
                                                  style: theme
                                                      .textTheme.bodySmall
                                                      ?.copyWith(
                                                    color:
                                                        scheme.onSurfaceVariant,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            if (item.status == 'pending')
                                              Container(
                                                margin: const EdgeInsets.only(
                                                    top: 4),
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                  vertical: 2,
                                                ),
                                                decoration: BoxDecoration(
                                                  color:
                                                      scheme.secondaryContainer,
                                                  borderRadius:
                                                      BorderRadius.circular(4),
                                                ),
                                                child: Text(
                                                  'Pending Review',
                                                  style: theme
                                                      .textTheme.labelSmall
                                                      ?.copyWith(
                                                    color: scheme
                                                        .onSecondaryContainer,
                                                  ),
                                                ),
                                              ),
                                            const SizedBox(height: 4),
                                            Text(
                                              item.messages.isNotEmpty
                                                  ? item.messages.last.text
                                                  : 'Tap to continue conversation...',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                color: scheme.onSurfaceVariant,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Icon(Icons.chevron_right,
                                          color: scheme.onSurfaceVariant),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: scheme.primary,
        foregroundColor: Colors.white,
        onPressed: _startNewChat,
        icon: const Icon(Icons.add),
        label: const Text('New Chat'),
      ),
    );
  }
}
