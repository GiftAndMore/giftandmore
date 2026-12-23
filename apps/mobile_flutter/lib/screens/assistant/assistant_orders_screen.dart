import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:gifts_and_more/models/models.dart';
import 'package:gifts_and_more/providers/auth_provider.dart';
import 'package:gifts_and_more/services/formatters.dart';
import 'package:gifts_and_more/services/mock_store.dart';
import 'package:gifts_and_more/services/supabase_service.dart';
import 'package:gifts_and_more/widgets/curved_header.dart';

class AssistantOrdersScreen extends StatefulWidget {
  const AssistantOrdersScreen({super.key});

  @override
  State<AssistantOrdersScreen> createState() => _AssistantOrdersScreenState();
}

class _AssistantOrdersScreenState extends State<AssistantOrdersScreen> {
  List<OrderModel> _orders = [];
  String _filter = 'all';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final isDemo = context.read<AuthProvider>().isDemoSession;
    final data = (!isDemo && SupabaseService.isReady)
        ? (await SupabaseService.fetchOrders() ?? [])
        : await MockStore.instance.getOrders();
    data.sort((a, b) {
      final ad = DateTime.tryParse(a.createdAt) ?? DateTime(1970);
      final bd = DateTime.tryParse(b.createdAt) ?? DateTime(1970);
      return bd.compareTo(ad);
    });
    if (!mounted) return;
    setState(() => _orders = data);
  }

  Color _statusColor(String status, ColorScheme scheme) {
    switch (status) {
      case 'placed':
      case 'pending':
        return const Color(0xFFF59E0B);
      case 'confirmed':
      case 'processing':
        return const Color(0xFF3B82F6);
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
    final filtered = _filter == 'all'
        ? _orders
        : _orders.where((o) => o.status == _filter).toList();

    return Scaffold(
      body: Column(
        children: [
          CurvedHeader(
            useGradient: true,
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Orders',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${_orders.length}',
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: ['all', 'placed', 'processing', 'delivered', 'cancelled']
                  .map((f) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(f[0].toUpperCase() + f.substring(1)),
                          selected: _filter == f,
                          onSelected: (_) => setState(() => _filter = f),
                        ),
                      ))
                  .toList(),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              child: filtered.isEmpty
                  ? ListView(
                      children: [
                        const SizedBox(height: 80),
                        Icon(Icons.inventory_2_outlined,
                            size: 48, color: scheme.outline),
                        const SizedBox(height: 12),
                        const Center(child: Text('No orders found')),
                      ],
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (_, i) {
                        final item = filtered[i];
                        final suffix = item.id.length > 4
                            ? item.id.substring(item.id.length - 4)
                            : item.id;
                        return Card(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () async {
                              await context
                                  .push('/assistant/manage-orders/${item.id}');
                              _load();
                            },
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Row(
                                        children: [
                                          CircleAvatar(
                                            backgroundColor:
                                                scheme.primaryContainer,
                                            child: Icon(
                                              Icons.inventory_2_outlined,
                                              color: scheme.primary,
                                              size: 20,
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'Order #${suffix.toUpperCase()}',
                                                style: theme
                                                    .textTheme.titleMedium
                                                    ?.copyWith(
                                                        fontWeight:
                                                            FontWeight.bold),
                                              ),
                                              Text(
                                                formatDateShort(item.createdAt),
                                                style: theme.textTheme.bodySmall
                                                    ?.copyWith(
                                                        color: scheme.outline),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: _statusColor(
                                              item.status, scheme),
                                          borderRadius:
                                              BorderRadius.circular(16),
                                        ),
                                        child: Text(
                                          item.status
                                              .replaceAll('_', ' ')
                                              .toUpperCase(),
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        '${item.items.length} ${item.items.length == 1 ? 'Item' : 'Items'}',
                                        style: TextStyle(
                                            color: scheme.onSurfaceVariant),
                                      ),
                                      Text(
                                        formatNaira(item.totalAmount),
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                          fontWeight: FontWeight.bold,
                                          color: scheme.primary,
                                        ),
                                      ),
                                    ],
                                  ),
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
    );
  }
}
