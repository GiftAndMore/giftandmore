import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:gifts_and_more/models/models.dart';
import 'package:gifts_and_more/providers/auth_provider.dart';
import 'package:gifts_and_more/services/formatters.dart';
import 'package:gifts_and_more/services/mock_store.dart';
import 'package:gifts_and_more/services/supabase_service.dart';
import 'package:gifts_and_more/widgets/curved_header.dart';
import 'package:gifts_and_more/widgets/feedback_dialog.dart';

class AssistantRequestDetailScreen extends StatefulWidget {
  final String id;

  const AssistantRequestDetailScreen({super.key, required this.id});

  @override
  State<AssistantRequestDetailScreen> createState() =>
      _AssistantRequestDetailScreenState();
}

class _AssistantRequestDetailScreenState
    extends State<AssistantRequestDetailScreen> {
  final _quoteAmountCtrl = TextEditingController();
  final _quoteMsgCtrl = TextEditingController();
  CustomRequestModel? _request;
  AppUser? _user;
  bool _loading = true;
  bool _updating = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _quoteAmountCtrl.dispose();
    _quoteMsgCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final auth = context.read<AuthProvider>();
    final userId = auth.currentUser?.id;
    final useLive = !auth.isDemoSession && SupabaseService.isReady;
    CustomRequestModel? found;
    AppUser? user;
    if (useLive) {
      found = await SupabaseService.fetchCustomRequestById(widget.id);
      user = userId != null
          ? await SupabaseService.fetchProfileById(userId)
          : auth.currentUser;
    } else {
      final reqs = await MockStore.instance.getRequests();
      found = reqs.where((r) => r.id == widget.id).firstOrNull;
      user = userId != null ? await MockStore.instance.getUser(userId) : null;
    }
    if (!mounted) return;
    final req = found;
    setState(() {
      _request = req;
      _user = user;
      if (req?.quoteAmount != null) {
        _quoteAmountCtrl.text = req!.quoteAmount!.toStringAsFixed(0);
      }
      if (req?.quoteMessage != null) {
        _quoteMsgCtrl.text = req!.quoteMessage!;
      }
      _loading = false;
    });
  }

  Future<void> _update(String status) async {
    if (_request == null) return;
    setState(() => _updating = true);
    final auth = context.read<AuthProvider>();
    final amount = status == 'quoted'
        ? double.tryParse(_quoteAmountCtrl.text.trim())
        : null;
    final msg = status == 'quoted' ? _quoteMsgCtrl.text.trim() : null;

    if (!auth.isDemoSession && SupabaseService.isReady) {
      final ok = status == 'quoted' && amount != null && msg != null
          ? await SupabaseService.sendOrderQuote(
              orderId: _request!.id,
              amount: amount,
              message: msg,
            )
          : await SupabaseService.updateOrderStatus(
              _request!.id,
              status,
              note: 'Status updated by ${_user?.fullName ?? 'Assistant'}',
            );
      if (!mounted) return;
      if (!ok) {
        setState(() => _updating = false);
        await showFeedbackDialog(
          context,
          title: 'Error',
          message: 'Failed to update request',
          type: FeedbackType.error,
        );
        return;
      }
      await _load();
      if (!mounted) return;
      setState(() => _updating = false);
      await showFeedbackDialog(
        context,
        title: 'Success',
        message: 'Request status updated to $status',
        type: FeedbackType.success,
        actions: [
          FeedbackAction(
            text: 'OK',
            onPressed: () {
              if (status == 'quoted' && context.canPop()) context.pop();
            },
          ),
        ],
      );
      return;
    }

    final updated = await MockStore.instance.updateRequestStatus(
      _request!.id,
      status,
      quoteAmount: amount,
      quoteMessage: msg,
    );
    if (!mounted) return;
    setState(() {
      _request = updated ?? _request;
      _updating = false;
    });
    await showFeedbackDialog(
      context,
      title: 'Success',
      message: 'Request status updated to $status',
      type: FeedbackType.success,
      actions: [
        FeedbackAction(
          text: 'OK',
          onPressed: () {
            if (status == 'quoted' && context.canPop()) context.pop();
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final req = _request;
    if (req == null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Request not found'),
              TextButton(
                  onPressed: () => context.pop(), child: const Text('Go Back')),
            ],
          ),
        ),
      );
    }

    final canManage =
        _user?.hasTask(AssistantTasks.manageCustomRequests) ?? false;
    final parsedBudget = num.tryParse(req.budget);
    final budgetLabel =
        parsedBudget != null ? formatNaira(parsedBudget) : req.budget;

    return Scaffold(
      body: Column(
        children: [
          CurvedHeader(
            useGradient: true,
            padding: const EdgeInsets.fromLTRB(8, 12, 16, 24),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: () => context.pop(),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        req.title ?? 'Request Details',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '#${req.id}',
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ),
                Chip(
                  label: Text(
                    req.status.replaceAll('_', ' ').toUpperCase(),
                    style: const TextStyle(fontSize: 10),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Details',
                            style: theme.textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 12),
                        _kv(context, 'Customer', req.userName),
                        _kv(context, 'Purpose', req.purpose),
                        _kv(context, 'Recipient', req.recipientDetails),
                        Text('Budget',
                            style: theme.textTheme.labelMedium
                                ?.copyWith(color: scheme.outline)),
                        Text(
                          budgetLabel,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: scheme.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 12),
                          child: Divider(),
                        ),
                        Text('Description',
                            style: theme.textTheme.labelMedium
                                ?.copyWith(color: scheme.outline)),
                        const SizedBox(height: 4),
                        Text(req.description),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                if (canManage &&
                    (req.status == 'new' || req.status == 'in_review'))
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text('Respond',
                              style: theme.textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 14),
                          TextField(
                            controller: _quoteAmountCtrl,
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setState(() {}),
                            decoration: const InputDecoration(
                                labelText: 'Quote Amount (₦)'),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _quoteMsgCtrl,
                            maxLines: 3,
                            onChanged: (_) => setState(() {}),
                            decoration: const InputDecoration(
                                labelText: 'Message to Customer'),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: scheme.error,
                                    side: BorderSide(color: scheme.error),
                                  ),
                                  onPressed: _updating
                                      ? null
                                      : () => _update('rejected'),
                                  child: const Text('Reject'),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: FilledButton(
                                  onPressed: _updating ||
                                          _quoteAmountCtrl.text.trim().isEmpty ||
                                          _quoteMsgCtrl.text.trim().isEmpty
                                      ? null
                                      : () => _update('quoted'),
                                  child: const Text('Send Quote'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                if (req.status == 'quoted')
                  Card(
                    color: scheme.secondaryContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Quote Sent',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: scheme.onSecondaryContainer,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                              'Amount: ${formatNaira(req.quoteAmount ?? 0)}'),
                          const SizedBox(height: 4),
                          Text(
                            '"${req.quoteMessage ?? ''}"',
                            style: const TextStyle(fontStyle: FontStyle.italic),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _kv(BuildContext context, String label, String value) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: theme.textTheme.labelMedium
                  ?.copyWith(color: theme.colorScheme.outline)),
          Text(value, style: theme.textTheme.bodyLarge),
        ],
      ),
    );
  }
}
