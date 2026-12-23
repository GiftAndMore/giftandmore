import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:gifts_and_more/models/models.dart';
import 'package:gifts_and_more/providers/auth_provider.dart';
import 'package:gifts_and_more/services/formatters.dart';
import 'package:gifts_and_more/services/mock_store.dart';
import 'package:gifts_and_more/services/supabase_service.dart';
import 'package:gifts_and_more/widgets/curved_header.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  List<OrderModel> _orders = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    setState(() => _loading = true);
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
    setState(() {
      _orders = data;
      _loading = false;
    });
  }

  ({Color bg, Color fg}) _statusColors(String status, BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    switch (status.toLowerCase()) {
      case 'delivered':
        return (
          bg: isDark ? const Color(0xFF064E3B) : const Color(0xFFDEF7EC),
          fg: isDark ? const Color(0xFF34D399) : const Color(0xFF03543F),
        );
      case 'pending':
      case 'cancelled':
      case 'failed':
        return (
          bg: isDark ? const Color(0xFF7F1D1D) : const Color(0xFFFDF2F2),
          fg: isDark ? const Color(0xFFF87171) : const Color(0xFF9B1C1C),
        );
      case 'processing':
      case 'confirmed':
      case 'placed':
        return (
          bg: isDark ? const Color(0xFF1E3A8A) : const Color(0xFFE1EFFE),
          fg: isDark ? const Color(0xFF60A5FA) : const Color(0xFF1E429F),
        );
      case 'shipped':
      case 'out_for_delivery':
        return (
          bg: isDark ? const Color(0xFF78350F) : const Color(0xFFFEF3C7),
          fg: isDark ? const Color(0xFFFBBF24) : const Color(0xFF92400E),
        );
      default:
        final scheme = Theme.of(context).colorScheme;
        return (
          bg: scheme.surfaceContainerHighest,
          fg: scheme.onSurfaceVariant,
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
          const CurvedHeader(
            radius: 20,
            padding: EdgeInsets.fromLTRB(20, 14, 20, 16),
            child: Text(
              'Order Details',
              style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _loadOrders,
              child: _loading && _orders.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : _orders.isEmpty
                      ? ListView(
                          children: [
                            const SizedBox(height: 120),
                            Icon(Icons.inventory_2_outlined,
                                size: 80, color: scheme.surfaceContainerHighest),
                            const SizedBox(height: 16),
                            Text(
                              'No orders yet',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.headlineSmall
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 8),
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 32),
                              child: Text(
                                'When you place an order, it will appear here.',
                                textAlign: TextAlign.center,
                                style:
                                    TextStyle(color: scheme.onSurfaceVariant),
                              ),
                            ),
                          ],
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: _orders.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 14),
                          itemBuilder: (_, i) {
                            final order = _orders[i];
                            final colors =
                                _statusColors(order.status, context);
                            return Card(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(16),
                                onTap: () =>
                                    context.push('/orders/${order.id}'),
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'Order #${order.id.length > 8 ? order.id.substring(0, 8) : order.id}',
                                                style: theme
                                                    .textTheme.titleMedium
                                                    ?.copyWith(
                                                        fontWeight:
                                                            FontWeight.bold),
                                              ),
                                              Text(
                                                formatDateShort(
                                                    order.createdAt),
                                                style: theme.textTheme.bodySmall
                                                    ?.copyWith(
                                                        color: scheme
                                                            .onSurfaceVariant),
                                              ),
                                            ],
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 10, vertical: 5),
                                            decoration: BoxDecoration(
                                              color: colors.bg,
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                            ),
                                            child: Text(
                                              order.status
                                                  .replaceAll('_', ' ')
                                                  .toUpperCase(),
                                              style: TextStyle(
                                                color: colors.fg,
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const Padding(
                                        padding:
                                            EdgeInsets.symmetric(vertical: 12),
                                        child: Divider(),
                                      ),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          const Text('Total Amount'),
                                          Text(
                                            formatNaira(order.totalAmount),
                                            style: theme.textTheme.titleMedium
                                                ?.copyWith(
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
