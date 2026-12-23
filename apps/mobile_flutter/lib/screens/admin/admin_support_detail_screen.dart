import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:gifts_and_more/models/models.dart';
import 'package:gifts_and_more/providers/auth_provider.dart';
import 'package:gifts_and_more/services/formatters.dart';
import 'package:gifts_and_more/services/mock_store.dart';
import 'package:gifts_and_more/services/supabase_service.dart';
import 'package:gifts_and_more/widgets/feedback_dialog.dart';

class AdminSupportDetailScreen extends StatefulWidget {
  final String id;

  const AdminSupportDetailScreen({super.key, required this.id});

  @override
  State<AdminSupportDetailScreen> createState() =>
      _AdminSupportDetailScreenState();
}

class _AdminSupportDetailScreenState extends State<AdminSupportDetailScreen> {
  final _msgCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  ConversationModel? _conv;
  List<AppUser> _assistants = [];
  bool _loading = true;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final isDemo = context.read<AuthProvider>().isDemoSession;
    ConversationModel? conv;
    List<AppUser> users;
    if (!isDemo && SupabaseService.isReady) {
      final results = await Future.wait([
        SupabaseService.fetchConversationById(widget.id),
        SupabaseService.fetchProfiles(),
      ]);
      conv = results[0] as ConversationModel?;
      users = (results[1] as List<AppUser>?) ?? [];
    } else {
      final results = await Future.wait([
        MockStore.instance.getConversation(widget.id),
        MockStore.instance.getUsers(),
      ]);
      conv = results[0] as ConversationModel?;
      users = results[1] as List<AppUser>;
    }
    if (!mounted) return;
    if (conv == null) {
      setState(() => _loading = false);
      await showFeedbackDialog(
        context,
        title: 'Error',
        message: 'Conversation not found',
        type: FeedbackType.error,
        actions: [FeedbackAction(text: 'OK', onPressed: () => context.pop())],
      );
      return;
    }
    setState(() {
      _conv = conv;
      _assistants = users
          .where((u) => u.role == UserRole.assistant && u.assistantEnabled)
          .toList();
      _loading = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.jumpTo(_scrollCtrl.position.maxScrollExtent);
      }
    });
  }

  Future<void> _send() async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty || _conv == null) return;
    setState(() => _sending = true);
    final isDemo = context.read<AuthProvider>().isDemoSession;
    if (!isDemo && SupabaseService.isReady) {
      final ok = await SupabaseService.sendConversationMessage(
        conversationId: _conv!.id,
        content: text,
        senderType: 'admin',
      );
      if (!mounted) return;
      if (!ok) {
        setState(() => _sending = false);
        await showFeedbackDialog(
          context,
          title: 'Error',
          message: 'Failed to send message',
          type: FeedbackType.error,
        );
        return;
      }
      _msgCtrl.clear();
      setState(() => _sending = false);
      await _load();
      return;
    }
    await MockStore.instance.addMessage(_conv!.id, text, 'admin');
    _msgCtrl.clear();
    if (!mounted) return;
    setState(() => _sending = false);
    await _load();
  }

  Future<void> _assign(String assistantId) async {
    if (_conv == null) return;
    final isDemo = context.read<AuthProvider>().isDemoSession;
    if (!isDemo && SupabaseService.isReady) {
      final ok = await SupabaseService.assignConversation(
        conversationId: _conv!.id,
        assistantId: assistantId,
      );
      if (!mounted) return;
      await showFeedbackDialog(
        context,
        title: ok ? 'Success' : 'Error',
        message: ok ? 'Conversation assigned' : 'Failed to assign conversation',
        type: ok ? FeedbackType.success : FeedbackType.error,
      );
      if (ok) await _load();
      return;
    }
    final updated = await MockStore.instance.updateConversation(
      _conv!.id,
      (c) => c.copyWith(assignedTo: assistantId, status: 'assigned'),
    );
    if (!mounted) return;
    setState(() => _conv = updated ?? _conv);
    await showFeedbackDialog(
      context,
      title: 'Success',
      message: 'Conversation assigned',
      type: FeedbackType.success,
    );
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
    final adminId = context.watch<AuthProvider>().currentUser?.id;

    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final conv = _conv;
    if (conv == null) return const SizedBox.shrink();

    final assigned =
        _assistants.where((a) => a.id == conv.assignedTo).firstOrNull;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              conv.userName,
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            Text(
              'Status: ${conv.status} • Assigned: ${assigned?.fullName ?? 'Unassigned'}',
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
        ),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.person_add_outlined),
            onSelected: _assign,
            itemBuilder: (_) {
              if (_assistants.isEmpty) {
                return const [
                  PopupMenuItem(
                    enabled: false,
                    child: Text('No assistants available'),
                  ),
                ];
              }
              return [
                const PopupMenuItem(
                  enabled: false,
                  child: Text('Assign to...'),
                ),
                const PopupMenuDivider(),
                ..._assistants.map(
                  (a) => PopupMenuItem(
                    value: a.id,
                    child: Text('${a.fullName} (${a.assistantStatus})'),
                  ),
                ),
              ];
            },
          ),
          if (conv.status != 'resolved')
            IconButton(
              icon: Icon(Icons.check_circle, color: scheme.primary),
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
              itemCount: conv.messages.length,
              itemBuilder: (_, i) {
                final m = conv.messages[i];
                if (m.isSystem) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        m.text,
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: scheme.outline),
                      ),
                    ),
                  );
                }
                final isMe = m.senderId == 'admin' || m.senderId == adminId;
                return Align(
                  alignment:
                      isMe ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.sizeOf(context).width * 0.8,
                    ),
                    decoration: BoxDecoration(
                      color: isMe
                          ? scheme.primaryContainer
                          : scheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(12),
                        topRight: const Radius.circular(12),
                        bottomLeft: Radius.circular(isMe ? 12 : 2),
                        bottomRight: Radius.circular(isMe ? 2 : 12),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          m.text,
                          style: TextStyle(
                            color: isMe
                                ? scheme.onPrimaryContainer
                                : scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          formatTime(m.createdAt),
                          style: const TextStyle(fontSize: 10),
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
              10,
              10,
              10,
              10 + MediaQuery.paddingOf(context).bottom,
            ),
            decoration: BoxDecoration(
              color: scheme.surface,
              border: Border(top: BorderSide(color: scheme.outlineVariant)),
            ),
            child: TextField(
              controller: _msgCtrl,
              enabled: conv.status != 'resolved',
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => _send(),
              decoration: InputDecoration(
                hintText: 'Type a message...',
                suffixIcon: IconButton(
                  icon: const Icon(Icons.send),
                  onPressed: (_sending ||
                          _msgCtrl.text.trim().isEmpty ||
                          conv.status == 'resolved')
                      ? null
                      : _send,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
