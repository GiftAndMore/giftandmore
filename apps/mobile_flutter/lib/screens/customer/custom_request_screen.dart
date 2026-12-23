import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:gifts_and_more/models/models.dart';
import 'package:gifts_and_more/providers/auth_provider.dart';
import 'package:gifts_and_more/services/mock_store.dart';
import 'package:gifts_and_more/services/supabase_service.dart';
import 'package:gifts_and_more/widgets/curved_header.dart';
import 'package:gifts_and_more/widgets/feedback_dialog.dart';

class CustomRequestScreen extends StatefulWidget {
  const CustomRequestScreen({super.key});

  @override
  State<CustomRequestScreen> createState() => _CustomRequestScreenState();
}

class _CustomRequestScreenState extends State<CustomRequestScreen> {
  final _formKey = GlobalKey<FormState>();
  final _purposeCtrl = TextEditingController();
  final _budgetMinCtrl = TextEditingController();
  final _budgetMaxCtrl = TextEditingController();
  final _detailsCtrl = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _purposeCtrl.dispose();
    _budgetMinCtrl.dispose();
    _budgetMaxCtrl.dispose();
    _detailsCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _submitting = true);

    final authUser = context.read<AuthProvider>().currentUser;
    final client = SupabaseService.client;
    final supaUser = client?.auth.currentUser;
    final userId =
        supaUser?.id ?? authUser?.id ?? '00000000-0000-0000-0000-000000000001';
    final userName = supaUser?.userMetadata?['full_name']?.toString() ??
        authUser?.fullName ??
        'Demo User';

    final purpose = _purposeCtrl.text.trim();
    final minB = _budgetMinCtrl.text.trim();
    final maxB = _budgetMaxCtrl.text.trim();
    final details = _detailsCtrl.text.trim();
    final requestText =
        'New Custom Request:\nPurpose: $purpose\nBudget: ₦$minB - ₦$maxB\nDetails: $details';

    try {
      if (client != null) {
        final conv = await client
            .from('conversations')
            .insert({
              'user_id': userId,
              'type': 'support',
              'title': 'Custom Request - $purpose',
            })
            .select()
            .single();
        final convId = conv['id'].toString();
        await client.from('messages').insert({
          'conversation_id': convId,
          'sender_id': userId,
          'content': requestText,
          'sender_type': 'user',
        });
        await client.from('messages').insert({
          'conversation_id': convId,
          'sender_id': '00000000-0000-0000-0000-000000000000',
          'content':
              "We've received your custom request! An agent will review it and get back to you shortly. In the meantime, feel free to add more details or select an option below:",
          'sender_type': 'bot',
        });
        if (!mounted) return;
        setState(() => _submitting = false);
        await showFeedbackDialog(
          context,
          title: 'Request Sent',
          message:
              'Your custom request has been submitted. You can track its progress in the support chat.',
          type: FeedbackType.success,
          actions: [
            FeedbackAction(
              text: 'Go to Chat',
              onPressed: () => context.push(
                  '/chat/room?conversationId=${Uri.encodeComponent(convId)}'),
            ),
          ],
        );
        return;
      }
      throw Exception('Demo mode');
    } catch (_) {
      await MockStore.instance.createRequest(
        CustomRequestModel(
          id: 'req-${DateTime.now().millisecondsSinceEpoch}',
          userId: userId,
          userName: userName,
          title: 'Custom Request - $purpose',
          purpose: purpose,
          budget: maxB,
          description: details,
          recipientDetails: 'Custom recipient',
          status: 'new',
          createdAt: DateTime.now().toIso8601String(),
        ),
      );

      final mockConv = await MockStore.instance.createConversation(
        userId: userId,
        userName: userName,
        title: 'Custom Request - $purpose',
        status: 'pending',
      );
      await MockStore.instance.addMessage(mockConv.id, requestText, userId);
      await MockStore.instance.addMessage(
        mockConv.id,
        "We've received your custom request! (Demo Mode) An agent will review it shortly.",
        '00000000-0000-0000-0000-000000000000',
      );

      if (!mounted) return;
      setState(() => _submitting = false);
      await showFeedbackDialog(
        context,
        title: 'Request Sent (Demo Mode)',
        message: 'Your custom request has been submitted for review.',
        type: FeedbackType.success,
        actions: [
          FeedbackAction(
            text: 'Go to Chat',
            onPressed: () => context.push(
                '/chat/room?conversationId=${Uri.encodeComponent(mockConv.id)}'),
          ),
        ],
      );
    }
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
                  onPressed: () => context.pop(),
                ),
                const Text(
                  'Custom Request',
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
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide(color: scheme.outlineVariant),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => context.push('/chat'),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 24,
                              backgroundColor: scheme.primaryContainer,
                              child: Icon(Icons.message_outlined,
                                  color: scheme.onPrimaryContainer),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Check Feedback',
                                    style: theme.textTheme.titleSmall
                                        ?.copyWith(fontWeight: FontWeight.bold),
                                  ),
                                  Text(
                                    'View replies from Admin/VA',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                        color: scheme.onSurfaceVariant),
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
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Tell us what you need',
                    style: theme.textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "We'll help you find the perfect gift.",
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 18),
                  Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24)),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextFormField(
                            controller: _purposeCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Occasion / Purpose',
                              hintText: 'e.g. Birthday, Anniversary',
                            ),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Purpose is required'
                                : null,
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _budgetMinCtrl,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(
                                    labelText: 'Min Budget',
                                    prefixText: '₦',
                                  ),
                                  validator: (v) =>
                                      RegExp(r'^\d+$').hasMatch(v?.trim() ?? '')
                                          ? null
                                          : 'Must be a number',
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: TextFormField(
                                  controller: _budgetMaxCtrl,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(
                                    labelText: 'Max Budget',
                                    prefixText: '₦',
                                  ),
                                  validator: (v) =>
                                      RegExp(r'^\d+$').hasMatch(v?.trim() ?? '')
                                          ? null
                                          : 'Must be a number',
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _detailsCtrl,
                            maxLines: 6,
                            decoration: const InputDecoration(
                              labelText: 'Preferences & Details',
                              hintText:
                                  'Describe the recipient, their likes, dislikes...',
                              alignLabelWithHint: true,
                            ),
                            validator: (v) =>
                                (v == null || v.trim().length < 10)
                                    ? 'Please provide more details'
                                    : null,
                          ),
                          const SizedBox(height: 20),
                          FilledButton(
                            onPressed: _submitting ? null : _submit,
                            child: _submitting
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text('Submit Request'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
