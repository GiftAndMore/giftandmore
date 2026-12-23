import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:gifts_and_more/models/models.dart';
import 'package:gifts_and_more/providers/auth_provider.dart';
import 'package:gifts_and_more/services/formatters.dart';
import 'package:gifts_and_more/services/mock_store.dart';
import 'package:gifts_and_more/services/supabase_service.dart';
import 'package:gifts_and_more/widgets/feedback_dialog.dart';

class AdminOrderDetailScreen extends StatefulWidget {
  final String id;

  const AdminOrderDetailScreen({super.key, required this.id});

  @override
  State<AdminOrderDetailScreen> createState() => _AdminOrderDetailScreenState();
}

class _AdminOrderDetailScreenState extends State<AdminOrderDetailScreen> {
  OrderModel? _order;
  bool _loading = true;

  static const _steps = [
    (label: 'Placed', value: 'placed'),
    (label: 'Confirmed', value: 'confirmed'),
    (label: 'Processing', value: 'processing'),
    (label: 'Shipped', value: 'shipped'),
    (label: 'Delivered', value: 'delivered'),
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final isDemo = context.read<AuthProvider>().isDemoSession;
    final data = (!isDemo && SupabaseService.isReady)
        ? await SupabaseService.fetchOrderById(widget.id)
        : await MockStore.instance.getOrder(widget.id);
    if (!mounted) return;
    setState(() {
      _order = data;
      _loading = false;
    });
  }

  Future<void> _updateStatus(String status) async {
    if (_order == null) return;
    final isDemo = context.read<AuthProvider>().isDemoSession;
    if (!isDemo && SupabaseService.isReady) {
      final ok = await SupabaseService.updateOrderStatus(
        _order!.id,
        status,
        note: 'Admin update',
      );
      if (!mounted) return;
      if (!ok) {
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
      await showFeedbackDialog(
        context,
        title: 'Success',
        message: 'Order status updated to $status',
        type: FeedbackType.success,
      );
      return;
    }
    final updated = await MockStore.instance
        .updateOrderStatus(_order!.id, status, note: 'Admin update');
    if (!mounted) return;
    setState(() => _order = updated ?? _order);
    await showFeedbackDialog(
      context,
      title: 'Success',
      message: 'Order status updated to $status',
      type: FeedbackType.success,
    );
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
        appBar: AppBar(title: const Text('Order')),
        body: const Center(child: Text('Order not found')),
      );
    }

    final shortId =
        order.id.contains('-') ? order.id.split('-').last : order.id;
    final currentIdx = _steps.indexWhere((s) => s.value == order.status);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        title: Text('Order #$shortId',
            style: const TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Current Status',
                          style: theme.textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold)),
                      PopupMenuButton<String>(
                        onSelected: _updateStatus,
                        itemBuilder: (_) => _steps
                            .map((s) => PopupMenuItem(
                                value: s.value, child: Text(s.label)))
                            .toList(),
                        child: Chip(
                          avatar: const Icon(Icons.edit, size: 16),
                          label: Text(order.status.toUpperCase()),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: List.generate(_steps.length, (i) {
                      final active = i <= currentIdx;
                      return Expanded(
                        child: Column(
                          children: [
                            Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: active
                                    ? scheme.primary
                                    : const Color(0xFFE5E7EB),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _steps[i].label,
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 10),
                            ),
                          ],
                        ),
                      );
                    }),
                  ),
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
                  Text('Order Items',
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  for (final item in order.items)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.inventory_2_outlined),
                      title: Text(item.productName),
                      subtitle: Text(
                          'Quantity: ${item.quantity} • ${formatNaira(item.price)}'),
                    ),
                  const Divider(),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Total Amount', style: theme.textTheme.titleMedium),
                      Text(
                        formatNaira(order.totalAmount),
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: scheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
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
                  Text('Customer Details',
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold)),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.person_outline),
                    title: const Text('Customer'),
                    subtitle: Text(order.userName),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.card_giftcard_outlined),
                    title: const Text('Recipient'),
                    subtitle: Text(
                        '${order.recipientName} (${order.recipientPhone})'),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.location_on_outlined),
                    title: const Text('Shipping Address'),
                    subtitle: Text(order.shippingAddress),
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
