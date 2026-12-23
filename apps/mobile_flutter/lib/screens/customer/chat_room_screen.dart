import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:gifts_and_more/models/models.dart';
import 'package:gifts_and_more/providers/auth_provider.dart';
import 'package:gifts_and_more/services/mock_store.dart';
import 'package:gifts_and_more/services/supabase_service.dart';
import 'package:gifts_and_more/widgets/chat_media_attachment.dart';
import 'package:gifts_and_more/widgets/curved_header.dart';
import 'package:gifts_and_more/widgets/smart_image.dart';

const String _botSenderId = '00000000-0000-0000-0000-000000000000';

const List<({String label, String value})> _botOptions = [
  (label: 'Request a custom gift', value: 'custom_request'),
  (label: 'Track my order', value: 'track_order'),
  (label: 'Return policy', value: 'return_policy'),
  (label: 'FAQ', value: 'faq'),
  (label: 'Make a complain', value: 'complain'),
  (label: 'Delay delivery', value: 'delay'),
  (label: 'Damage goods', value: 'damage'),
  (label: 'Wrong gift delivered', value: 'wrong_gift'),
  (label: 'Cancel my order', value: 'cancel'),
];

const Map<String, String> _botResponses = {
  'custom_request':
      "You can create a custom request directly from the Home screen or by visiting the 'Custom Request' tab. We'll provide you with quotes within 24 hours!",
  'track_order':
      "To track your order, please visit the 'Orders' tab and click on the specific order. You'll see real-time updates there.",
  'return_policy':
      'Our return policy allows for returns within 48 hours for damaged or wrong items. Please ensure the packaging is intact.',
  'faq':
      'Visit our Help Center in the Profile tab for a full list of FAQs, or ask me something specific here!',
  'complain':
      "We're sorry to hear that. Please describe your issue in detail, and a human agent will join this chat shortly to assist you.",
  'delay':
      'We apologize for the delay. We are looking into it and will provide an update within the hour.',
  'damage':
      "Oh no! Please take a photo of the damaged item and upload it here. We'll initiate a replacement or refund immediately.",
  'wrong_gift':
      "We apologize for the mistake. Please upload a photo of the item you received, and we'll send the correct one right away.",
  'cancel':
      "To cancel an order, go to the 'Orders' tab. If the order hasn't been processed yet, you'll see a 'Cancel' button there.",
};

class _RoomMessage {
  final String id;
  final String senderType; // 'user' | 'bot' | 'agent'
  final String content;
  final String createdAt;
  final List<String> attachmentUrls;

  const _RoomMessage({
    required this.id,
    required this.senderType,
    required this.content,
    required this.createdAt,
    this.attachmentUrls = const [],
  });
}

class ChatRoomScreen extends StatefulWidget {
  final String? conversationId;
  final String? orderId;

  const ChatRoomScreen({super.key, this.conversationId, this.orderId});

  @override
  State<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends State<ChatRoomScreen> {
  final _inputCtrl = TextEditingController();
  final List<_RoomMessage> _messages = [];
  String? _activeConvId;
  bool _showOptions = false;
  RealtimeChannel? _channel;

  String _currentUserId() {
    final supaUser = SupabaseService.client?.auth.currentUser;
    if (supaUser != null) return supaUser.id;
    return context.read<AuthProvider>().currentUser?.id ??
        '00000000-0000-0000-0000-000000000001';
  }

  @override
  void initState() {
    super.initState();
    _initChat();
  }

  @override
  void dispose() {
    final channel = _channel;
    if (channel != null) {
      SupabaseService.client?.removeChannel(channel);
    }
    _inputCtrl.dispose();
    super.dispose();
  }

  Future<void> _initChat() async {
    var convId = widget.conversationId;
    final userId = _currentUserId();

    if (convId != null &&
        (convId.startsWith('mock') || convId.startsWith('conv-'))) {
      _activeConvId = convId;
      final mockConv = await MockStore.instance.getConversation(convId);
      if (!mounted) return;
      if (mockConv != null) {
        final formatted = mockConv.messages.map((m) {
          final senderType = m.senderId == userId
              ? 'user'
              : (m.senderId == _botSenderId ? 'bot' : 'agent');
          return _RoomMessage(
            id: m.id,
            senderType: senderType,
            content: m.text,
            createdAt: m.createdAt,
            attachmentUrls: m.attachments.map((a) => a.path).toList(),
          );
        }).toList();
        setState(() {
          _messages
            ..clear()
            ..addAll(formatted.reversed);
          if (formatted.isNotEmpty &&
              formatted.last.content.contains('Please select an option below')) {
            _showOptions = true;
          }
        });
      } else {
        setState(() {
          _messages
            ..clear()
            ..add(_RoomMessage(
              id: 'welcome-1',
              senderType: 'bot',
              content:
                  'Hello! Welcome to our Support. This is a Demo Chat Mode. How can we help you today? Please select an option below:',
              createdAt: DateTime.now().toIso8601String(),
            ));
          _showOptions = true;
        });
      }
      return;
    }

    final client = SupabaseService.client;
    if (client != null && convId != null) {
      _activeConvId = convId;
      try {
        final data = await client
            .from('messages')
            .select('*, message_attachments(*)')
            .eq('conversation_id', convId)
            .order('created_at', ascending: false);
        if (!mounted) return;
        final loaded = data.map((row) {
          final map = Map<String, dynamic>.from(row);
          final atts = (map['message_attachments'] as List?)
                  ?.whereType<Map>()
                  .map((e) => e['path'].toString())
                  .toList() ??
              const <String>[];
          return _RoomMessage(
            id: map['id'].toString(),
            senderType: map['sender_type']?.toString() ?? 'agent',
            content: map['content']?.toString() ?? '',
            createdAt: map['created_at']?.toString() ??
                DateTime.now().toIso8601String(),
            attachmentUrls: atts,
          );
        }).toList();
        setState(() {
          _messages
            ..clear()
            ..addAll(loaded);
          if (loaded.any((m) =>
              m.senderType == 'bot' &&
              m.content.contains('Please select an option below'))) {
            _showOptions = true;
          }
        });
        _channel = client
            .channel('chat-$convId')
            .onPostgresChanges(
              event: PostgresChangeEvent.insert,
              schema: 'public',
              table: 'messages',
              filter: PostgresChangeFilter(
                type: PostgresChangeFilterType.eq,
                column: 'conversation_id',
                value: convId,
              ),
              callback: (payload) {
                final rec = payload.newRecord;
                if (!mounted) return;
                setState(() {
                  _messages.insert(
                    0,
                    _RoomMessage(
                      id: rec['id'].toString(),
                      senderType: rec['sender_type']?.toString() ?? 'agent',
                      content: rec['content']?.toString() ?? '',
                      createdAt: rec['created_at']?.toString() ??
                          DateTime.now().toIso8601String(),
                    ),
                  );
                });
              },
            )
            .subscribe();
        return;
      } catch (_) {}
    }

    if (!mounted) return;
    setState(() {
      _activeConvId = convId ?? 'mock-fallback';
      _messages
        ..clear()
        ..add(_RoomMessage(
          id: 'welcome-fallback',
          senderType: 'bot',
          content:
              "Welcome! We're in Demo Chat Mode. How can we help you today? Please select an option below:",
          createdAt: DateTime.now().toIso8601String(),
        ));
      _showOptions = true;
    });
  }

  Future<void> _sendMessage({
    String? text,
    String senderType = 'user',
    String? attachmentUrl,
    String mimeType = 'text/plain',
  }) async {
    final content = (text ?? _inputCtrl.text).trim();
    if (content.isEmpty && attachmentUrl == null) return;
    final convId = _activeConvId;
    if (convId == null) return;

    final userId = _currentUserId();
    if (senderType == 'user' && text == null) {
      _inputCtrl.clear();
    }

    if (convId.startsWith('mock') || convId.startsWith('conv-')) {
      final attachments = attachmentUrl != null
          ? [
              MessageAttachmentModel(
                id: 'att-${DateTime.now().millisecondsSinceEpoch}',
                path: attachmentUrl,
                mimeType: mimeType,
              ),
            ]
          : const <MessageAttachmentModel>[];
      await MockStore.instance.addMessage(
        convId,
        content,
        senderType == 'user' ? userId : _botSenderId,
        attachments: attachments,
      );
      if (!mounted) return;
      setState(() {
        _messages.insert(
          0,
          _RoomMessage(
            id: 'local-${DateTime.now().millisecondsSinceEpoch}',
            senderType: senderType,
            content: content,
            createdAt: DateTime.now().toIso8601String(),
            attachmentUrls: attachmentUrl != null ? [attachmentUrl] : const [],
          ),
        );
        if (senderType == 'user' && content.toLowerCase().contains('help')) {
          _showOptions = true;
        }
      });
      return;
    }

    final client = SupabaseService.client;
    if (client != null) {
      try {
        final msg = await client
            .from('messages')
            .insert({
              'conversation_id': convId,
              'sender_id': senderType == 'user' ? userId : _botSenderId,
              'content': content,
              'sender_type': senderType,
            })
            .select()
            .single();
        if (attachmentUrl != null) {
          await client.from('message_attachments').insert({
            'message_id': msg['id'],
            'bucket': 'chat-media',
            'path': attachmentUrl,
            'mime_type': mimeType,
          });
        }
        return;
      } catch (_) {}
    }

    if (!mounted) return;
    setState(() {
      _messages.insert(
        0,
        _RoomMessage(
          id: 'local-${DateTime.now().millisecondsSinceEpoch}',
          senderType: senderType,
          content: content,
          createdAt: DateTime.now().toIso8601String(),
          attachmentUrls: attachmentUrl != null ? [attachmentUrl] : const [],
        ),
      );
    });
  }

  Future<void> _selectOption(({String label, String value}) opt) async {
    setState(() => _showOptions = false);
    await _sendMessage(text: opt.label, senderType: 'user');
    await Future.delayed(const Duration(seconds: 1));
    if (!mounted) return;
    final reply = _botResponses[opt.value] ??
        'Thank you for the selection. How else can I help you?';
    await _sendMessage(text: reply, senderType: 'bot');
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
                      context.canPop() ? context.pop() : context.go('/chat'),
                ),
                const Text(
                  'Support Chat',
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
            child: ListView.builder(
              reverse: true,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length + (_showOptions ? 1 : 0),
              itemBuilder: (_, index) {
                if (_showOptions && index == 0) {
                  return Card(
                    margin: const EdgeInsets.only(top: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide(color: scheme.outlineVariant),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Select an option:',
                            style: theme.textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: _botOptions
                                .map((opt) => ActionChip(
                                      label: Text(opt.label),
                                      onPressed: () => _selectOption(opt),
                                    ))
                                .toList(),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final msg = _messages[_showOptions ? index - 1 : index];
                final isMe = msg.senderType == 'user';
                final isBot = msg.senderType == 'bot';
                return Align(
                  alignment:
                      isMe ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.sizeOf(context).width * 0.82,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        if (!isMe) ...[
                          CircleAvatar(
                            radius: 16,
                            backgroundColor: isBot
                                ? scheme.secondaryContainer
                                : scheme.primaryContainer,
                            child: Icon(
                              isBot ? Icons.smart_toy : Icons.support_agent,
                              size: 18,
                              color: isBot
                                  ? scheme.onSecondaryContainer
                                  : scheme.onPrimaryContainer,
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(
                              color: isMe
                                  ? scheme.primary
                                  : scheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.only(
                                topLeft: const Radius.circular(18),
                                topRight: const Radius.circular(18),
                                bottomLeft: Radius.circular(isMe ? 18 : 2),
                                bottomRight: Radius.circular(isMe ? 2 : 18),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (msg.content.isNotEmpty)
                                  Text(
                                    msg.content,
                                    style: TextStyle(
                                      fontSize: 15,
                                      height: 1.35,
                                      color: isMe
                                          ? Colors.white
                                          : scheme.onSurfaceVariant,
                                    ),
                                  ),
                                for (final url in msg.attachmentUrls) ...[
                                  const SizedBox(height: 8),
                                  SmartImage(
                                    url: url,
                                    width: 220,
                                    height: 220,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ],
                              ],
                            ),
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
              8,
              10,
              8,
              10 + MediaQuery.paddingOf(context).bottom,
            ),
            decoration: BoxDecoration(
              color: scheme.surface,
              border: Border(top: BorderSide(color: scheme.outlineVariant)),
            ),
            child: Row(
              children: [
                ChatMediaAttachment(
                  onSend: (url, mime) => _sendMessage(
                    text: '',
                    attachmentUrl: url,
                    mimeType: mime,
                  ),
                ),
                Expanded(
                  child: TextField(
                    controller: _inputCtrl,
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => _sendMessage(),
                    decoration: InputDecoration(
                      hintText: 'Type a message...',
                      filled: true,
                      fillColor: scheme.surfaceContainerHighest,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(22),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(22),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(22),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed:
                      _inputCtrl.text.trim().isEmpty ? null : () => _sendMessage(),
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
