import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:gifts_and_more/models/models.dart';
import 'package:gifts_and_more/services/formatters.dart';
import 'package:gifts_and_more/services/mock_store.dart';
import 'package:gifts_and_more/widgets/feedback_dialog.dart';

class AdminRequestDetailScreen extends StatefulWidget {
  final String id;

  const AdminRequestDetailScreen({super.key, required this.id});

  @override
  State<AdminRequestDetailScreen> createState() =>
      _AdminRequestDetailScreenState();
}

class _AdminRequestDetailScreenState extends State<AdminRequestDetailScreen> {
  final _amountCtrl = TextEditingController();
  final _messageCtrl = TextEditingController();
  CustomRequestModel? _req;
  bool _loading = true;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _messageCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final list = await MockStore.instance.getRequests();
    final found = list.where((r) => r.id == widget.id).firstOrNull;
    if (!mounted) return;
    if (found == null) {
      setState(() => _loading = false);
      await showFeedbackDialog(
        context,
        title: 'Error',
        message: 'Request not found',
        type: FeedbackType.error,
        actions: [FeedbackAction(text: 'OK', onPressed: () => context.pop())],
      );
      return;
    }
    setState(() {
      _req = found;
      _amountCtrl.text = found.quoteAmount?.toStringAsFixed(0) ?? '';
      _messageCtrl.text = found.quoteMessage ?? '';
      _loading = false;
    });
  }

  Future<void> _sendQuote() async {
    final amountText = _amountCtrl.text.trim();
    final msg = _messageCtrl.text.trim();
    if (amountText.isEmpty || msg.isEmpty) {
      await showFeedbackDialog(
        context,
        title: 'Error',
        message: 'Amount and Message are required',
        type: FeedbackType.error,
      );
      return;
    }
    setState(() => _sending = true);
    await MockStore.instance.updateRequestStatus(
      _req!.id,
      'quoted',
      quoteAmount: double.tryParse(amountText),
      quoteMessage: msg,
    );
    if (!mounted) return;
    setState(() => _sending = false);
    await showFeedbackDialog(
      context,
      title: 'Success',
      message: 'Quote sent successfully',
      type: FeedbackType.success,
    );
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final req = _req;
    if (req == null) return const SizedBox.shrink();

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        title: const Text('Request Details',
            style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(req.purpose,
                      style: theme.textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(req.description),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Divider(),
                  ),
                  Text('User: ${req.userName}'),
                  Text('Budget: ${req.budget}'),
                  Text('Recipient: ${req.recipientDetails}'),
                  Text('Status: ${req.status}'),
                  const SizedBox(height: 6),
                  Text(
                    'Submitted: ${formatDateTime(req.createdAt)}',
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ),
          if (req.status != 'paid' && req.status != 'closed') ...[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Send Quote',
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _amountCtrl,
                      enabled: req.status != 'quoted',
                      keyboardType: TextInputType.number,
                      decoration:
                          const InputDecoration(labelText: 'Quote Amount (₦)'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _messageCtrl,
                      enabled: req.status != 'quoted',
                      maxLines: 4,
                      decoration: const InputDecoration(labelText: 'Message'),
                    ),
                    if (req.status != 'quoted') ...[
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: _sending ? null : _sendQuote,
                        child: const Text('Send Quote'),
                      ),
                    ] else ...[
                      const SizedBox(height: 12),
                      Text(
                        'Quote already sent.',
                        style: TextStyle(color: scheme.primary),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
