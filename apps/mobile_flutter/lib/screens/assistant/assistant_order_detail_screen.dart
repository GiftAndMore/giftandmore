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

class AssistantOrderDetailScreen extends StatefulWidget {
  final String id;

  const AssistantOrderDetailScreen({super.key, required this.id});

  @override
  State<AssistantOrderDetailScreen> createState() =>
      _AssistantOrderDetailScreenState();
}

class _AssistantOrderDetailScreenState
    extends State<AssistantOrderDetailScreen> {
  OrderModel? _order;
  AppUser? _user;
  bool _loading = true;
  bool _updating = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  bool get _useLive =>
      SupabaseService.isReady && !context.read<AuthProvider>().isDemoSession;

  Future<void> _load() async {
    final auth = context.read<AuthProvider>();
    final userId = auth.currentUser?.id;
    final order = _useLive
        ? await SupabaseService.fetchOrderById(widget.id)
        : await MockStore.instance.getOrder(widget.id);
    final user = _useLive
        ? (userId != null
            ? await SupabaseService.fetchProfileById(userId)
            : auth.currentUser)
        : (userId != null ? await MockStore.instance.getUser(userId) : null);
    if (!mounted) return;
    setState(() {
      _order = order;
      _user = user;
      _loading = false;
    });
  }

  Future<void> _updateStatus(String nextStatus) async {
    if (_order == null) return;
    setState(() => _updating = true);
    final note =
        'Status updated to $nextStatus by ${_user?.fullName ?? 'Assistant'}';
    if (_useLive) {
      final ok = await SupabaseService.updateOrderStatus(
        _order!.id,
        nextStatus,
        note: note,
      );
      if (!mounted) return;
      if (!ok) {
        setState(() => _updating = false);
        await showFeedbackDialog(
          context,
          title: 'Error',
          message: 'Failed to update order status',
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
        message: 'Order status updated to $nextStatus',
        type: FeedbackType.success,
      );
      return;
    }
    final updated = await MockStore.instance.updateOrderStatus(
      _order!.id,
      nextStatus,
      note: note,
    );
    if (!mounted) return;
    setState(() {
      _order = updated ?? _order;
      _updating = false;
    });
    await showFeedbackDialog(
      context,
      title: 'Success',
      message: 'Order status updated to $nextStatus',
      type: FeedbackType.success,
    );
  }

  Color _statusColor(String status, ColorScheme scheme) {
    switch (status) {
      case 'placed':
      case 'pending':
        return const Color(0xFFF59E0B);
      case 'confirmed':
      case 'processing':
        return const Color(0xFF3B82F6);
      case 'out_for_delivery':
        return const Color(0xFF8B5CF6);
      case 'delivered':
        return const Color(0xFF10B981);
      case 'cancelled':
        return const Color(0xFFEF4444);
      default:
        return scheme.outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final order = _order;
    if (order == null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Order not found'),
              TextButton(
                  onPressed: () => context.pop(), child: const Text('Go Back')),
            ],
          ),
        ),
      );
    }

    final canUpdate = _user?.hasTask(AssistantTasks.updateOrders) ?? false;
    Widget? actionBtn;
    if (canUpdate) {
      if (order.status == 'placed' || order.status == 'confirmed') {
        actionBtn = FilledButton(
          style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF3B82F6)),
          onPressed: _updating ? null : () => _updateStatus('processing'),
          child: const Text('Start Processing'),
        );
      } else if (order.status == 'processing') {
        actionBtn = FilledButton(
          style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF8B5CF6)),
          onPressed: _updating ? null : () => _updateStatus('out_for_delivery'),
          child: const Text('Mark Out for Delivery'),
        );
      } else if (order.status == 'out_for_delivery') {
        actionBtn = FilledButton(
          style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF10B981)),
          onPressed: _updating ? null : () => _updateStatus('delivered'),
          child: const Text('Mark Delivered'),
        );
      }
    }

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
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Order Details',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '#${order.id}',
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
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
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Current Status',
                                style: theme.textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.bold)),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: _statusColor(order.status, scheme),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Text(
                                order.status
                                    .replaceAll('_', ' ')
                                    .toUpperCase(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 12),
                          child: Divider(),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Order Date',
                                    style: theme.textTheme.bodySmall
                                        ?.copyWith(color: scheme.outline)),
                                Text(formatDateTime(order.createdAt)),
                              ],
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text('Total Amount',
                                    style: theme.textTheme.bodySmall
                                        ?.copyWith(color: scheme.outline)),
                                Text(
                                  formatNaira(order.totalAmount),
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    color: scheme.primary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        if (actionBtn != null) ...[
                          const SizedBox(height: 16),
                          actionBtn,
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Customer',
                            style: theme.textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 10),
                        Text('Name: ${order.userName}'),
                        Text(
                            'Recipient: ${order.recipientName} (${order.recipientPhone})'),
                        Text('Shipping Address: ${order.shippingAddress}'),
                        if (order.notes != null && order.notes!.isNotEmpty)
                          Text('Notes: ${order.notes}',
                              style:
                                  const TextStyle(fontStyle: FontStyle.italic)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Order Items (${order.items.length})',
                            style: theme.textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 12),
                        for (var i = 0; i < order.items.length; i++) ...[
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(order.items[i].productName,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w600)),
                                    Text('Qty: ${order.items[i].quantity}',
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(color: scheme.outline)),
                                  ],
                                ),
                              ),
                              Text(
                                formatNaira(
                                    order.items[i].price * order.items[i].quantity),
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                          if (i < order.items.length - 1)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 10),
                              child: Divider(),
                            ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Timeline',
                            style: theme.textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 12),
                        for (var i = 0; i < order.timeline.length; i++) ...[
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 10,
                                height: 10,
                                margin: const EdgeInsets.only(top: 5),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: i == order.timeline.length - 1
                                      ? scheme.primary
                                      : scheme.outline,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        order.timeline[i].status
                                            .replaceAll('_', ' ')
                                            .toUpperCase(),
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold),
                                      ),
                                      Text(
                                        formatDateTime(order.timeline[i].date),
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(color: scheme.outline),
                                      ),
                                      if (order.timeline[i].note != null)
                                        Text(order.timeline[i].note!,
                                            style: theme.textTheme.bodySmall),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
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
}
