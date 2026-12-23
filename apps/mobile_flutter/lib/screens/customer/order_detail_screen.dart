import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:gifts_and_more/models/models.dart';
import 'package:gifts_and_more/providers/auth_provider.dart';
import 'package:gifts_and_more/services/formatters.dart';
import 'package:gifts_and_more/services/mock_store.dart';
import 'package:gifts_and_more/services/supabase_service.dart';
import 'package:gifts_and_more/widgets/curved_header.dart';
import 'package:gifts_and_more/widgets/smart_image.dart';

class OrderDetailScreen extends StatefulWidget {
  final String id;

  const OrderDetailScreen({super.key, required this.id});

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  OrderModel? _order;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final isDemo = context.read<AuthProvider>().isDemoSession;
    final found = (!isDemo && SupabaseService.isReady)
        ? await SupabaseService.fetchOrderById(widget.id)
        : await MockStore.instance.getOrder(widget.id);
    if (!mounted) return;
    setState(() {
      _order = found;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    if (_loading) {
      return const Scaffold(
        body: Center(child: Text('Loading details...')),
      );
    }

    final order = _order;
    if (order == null) {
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
                    onPressed: () => context.go('/orders'),
                  ),
                  const Text(
                    'Track Order',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 22,
                    ),
                  ),
                ],
              ),
            ),
            const Expanded(
              child: Center(child: Text('Order not found')),
            ),
          ],
        ),
      );
    }

    final displayId = order.id.toUpperCase();
    final shortId =
        displayId.length > 10 ? displayId.substring(0, 10) : displayId;
    final statusLabel = order.status.toUpperCase();
    final total = order.totalAmount;
    final dateStr = formatDateShort(order.createdAt);
    final items = order.items;
    final recipientName = order.recipientName;
    final recipientPhone = order.recipientPhone;
    final shippingAddress = order.shippingAddress;
    final note = order.notes ?? '';

    const steps = ['placed', 'confirmed', 'processing', 'shipped', 'delivered'];
    final currentIdx = steps.indexOf(order.status.toLowerCase());
    final resolvedIdx = currentIdx == -1 ? 0 : currentIdx;
    const stepLabels = [
      'Order Placed',
      'Payment Confirmed',
      'Processing',
      'Shipped',
      'Delivered',
    ];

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
                  onPressed: () => context.go('/orders'),
                ),
                const Text(
                  'Track Order',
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
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  elevation: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Order ID',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                        color: scheme.onSurfaceVariant)),
                                Text(
                                  '#$shortId',
                                  style: theme.textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                            Chip(
                              backgroundColor: scheme.primaryContainer,
                              label: Text(
                                statusLabel.replaceAll('_', ' '),
                                style: TextStyle(
                                  color: scheme.onPrimaryContainer,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 10,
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
                            Row(
                              children: [
                                Icon(Icons.calendar_today,
                                    size: 16, color: scheme.primary),
                                const SizedBox(width: 6),
                                Text(dateStr,
                                    style: theme.textTheme.bodySmall),
                              ],
                            ),
                            Row(
                              children: [
                                Icon(Icons.account_balance_wallet_outlined,
                                    size: 16, color: scheme.primary),
                                const SizedBox(width: 6),
                                Text(formatNaira(total),
                                    style: theme.textTheme.bodySmall?.copyWith(
                                        fontWeight: FontWeight.w600)),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Tracking Status',
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: List.generate(stepLabels.length, (i) {
                        final completed = i <= resolvedIdx;
                        final isCurrent = i == resolvedIdx;
                        final isLast = i == stepLabels.length - 1;
                        return IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              SizedBox(
                                width: 30,
                                child: Column(
                                  children: [
                                    Container(
                                      width: 22,
                                      height: 22,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: completed
                                            ? const Color(0xFF10B981)
                                            : const Color(0xFFE5E7EB),
                                        border: isCurrent
                                            ? Border.all(
                                                color: const Color(0xFFD1FAE5),
                                                width: 3,
                                              )
                                            : null,
                                      ),
                                      child: completed
                                          ? const Icon(Icons.check,
                                              size: 12, color: Colors.white)
                                          : null,
                                    ),
                                    if (!isLast)
                                      Expanded(
                                        child: Container(
                                          width: 2,
                                          color: completed
                                              ? const Color(0xFF10B981)
                                              : const Color(0xFFE5E7EB),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              Expanded(
                                child: Padding(
                                  padding: EdgeInsets.only(
                                    left: 10,
                                    bottom: isLast ? 0 : 20,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        stepLabels[i],
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: completed
                                              ? FontWeight.bold
                                              : FontWeight.normal,
                                          color: completed
                                              ? scheme.onSurface
                                              : scheme.onSurfaceVariant,
                                        ),
                                      ),
                                      if (isCurrent)
                                        Text(
                                          'Our agent is currently handling your gift.',
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                            color: scheme.primary,
                                            fontStyle: FontStyle.italic,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Gift Items',
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        for (var i = 0; i < items.length; i++) ...[
                          Row(
                            children: [
                              SmartImage(
                                url: items[i].image,
                                width: 60,
                                height: 60,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      items[i].productName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.titleSmall,
                                    ),
                                    Text(
                                      'Qty: ${items[i].quantity}',
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                              color: scheme.onSurfaceVariant),
                                    ),
                                    Text(
                                      formatNaira(items[i].price),
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(
                                        color: scheme.primary,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          if (i != items.length - 1)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 12),
                              child: Divider(),
                            ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Delivery Details',
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 18,
                              backgroundColor: scheme.primaryContainer,
                              child: Icon(Icons.favorite_outline,
                                  size: 20, color: scheme.onPrimaryContainer),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(recipientName,
                                    style: theme.textTheme.titleSmall),
                                Text(
                                  recipientPhone,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                      color: scheme.onSurfaceVariant),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 12),
                          child: Divider(),
                        ),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.location_on,
                                size: 18, color: scheme.primary),
                            const SizedBox(width: 10),
                            Expanded(child: Text(shippingAddress)),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.sticky_note_2_outlined,
                                size: 18, color: scheme.primary),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                '"$note"',
                                style: const TextStyle(
                                    fontStyle: FontStyle.italic),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: () => context.push('/chat'),
                  icon: const Icon(Icons.chat),
                  label: const Text('Chat with Personal Assistant'),
                ),
                const SizedBox(height: 28),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
