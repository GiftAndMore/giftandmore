import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:gifts_and_more/models/models.dart';
import 'package:gifts_and_more/providers/auth_provider.dart';
import 'package:gifts_and_more/services/formatters.dart';
import 'package:gifts_and_more/services/mock_store.dart';
import 'package:gifts_and_more/services/supabase_service.dart';
import 'package:gifts_and_more/widgets/smart_image.dart';

class AssistantProductsScreen extends StatefulWidget {
  const AssistantProductsScreen({super.key});

  @override
  State<AssistantProductsScreen> createState() =>
      _AssistantProductsScreenState();
}

class _AssistantProductsScreenState extends State<AssistantProductsScreen> {
  final _searchCtrl = TextEditingController();
  List<StoreProduct> _products = [];
  bool _hasAdd = false;
  bool _hasManage = false;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final auth = context.read<AuthProvider>();
    final useLive = SupabaseService.isReady && !auth.isDemoSession;
    final userId = auth.currentUser?.id;
    final user = useLive
        ? (userId != null
            ? await SupabaseService.fetchProfileById(userId)
            : auth.currentUser)
        : (userId != null ? await MockStore.instance.getUser(userId) : null);
    final list = useLive
        ? (await SupabaseService.fetchProducts() ?? [])
        : await MockStore.instance.getProducts();
    if (!mounted) return;
    setState(() {
      _products = list;
      _hasAdd = user?.hasTask(AssistantTasks.addProducts) ?? false;
      _hasManage = user?.hasTask(AssistantTasks.manageProducts) ?? false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final filtered = _products
        .where((p) => p.name.toLowerCase().contains(_query.toLowerCase()))
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Products',
            style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _query = v),
              decoration: const InputDecoration(
                hintText: 'Search products...',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                itemCount: filtered.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (_, i) {
                  final item = filtered[i];
                  return Card(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: _hasManage
                          ? () async {
                              await context.push(
                                  '/assistant/manage-products/${item.id}');
                              _load();
                            }
                          : null,
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            SmartImage(
                              url: item.images.isNotEmpty
                                  ? item.images.first
                                  : null,
                              width: 60,
                              height: 60,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.name,
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(fontWeight: FontWeight.bold),
                                  ),
                                  const SizedBox(height: 4),
                                  if (item.isOnSale && item.salesPrice != null)
                                    Row(
                                      children: [
                                        Text(
                                          formatNaira(item.salesPrice!),
                                          style: TextStyle(
                                            color: scheme.primary,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          formatNaira(item.price),
                                          style: TextStyle(
                                            decoration:
                                                TextDecoration.lineThrough,
                                            color: scheme.onSurfaceVariant,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 4, vertical: 1),
                                          decoration: BoxDecoration(
                                            border: Border.all(
                                                color: scheme.primary),
                                            borderRadius:
                                                BorderRadius.circular(4),
                                          ),
                                          child: Text(
                                            '-${item.discountPercent}%',
                                            style: TextStyle(
                                              color: scheme.primary,
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ],
                                    )
                                  else
                                    Text(formatNaira(item.price)),
                                  const SizedBox(height: 4),
                                  Wrap(
                                    spacing: 6,
                                    children: [
                                      if (item.categories.isNotEmpty)
                                        Chip(
                                          visualDensity: VisualDensity.compact,
                                          label: Text(
                                            item.categories.join(', '),
                                            style:
                                                const TextStyle(fontSize: 10),
                                          ),
                                        ),
                                      Chip(
                                        visualDensity: VisualDensity.compact,
                                        label: Text(
                                          'Stock: ${item.stock}',
                                          style: const TextStyle(fontSize: 10),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            if (_hasManage)
                              const Icon(Icons.edit_outlined, size: 20),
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
      floatingActionButton: _hasAdd
          ? FloatingActionButton.extended(
              onPressed: () async {
                await context.push('/assistant/manage-products/new');
                _load();
              },
              icon: const Icon(Icons.add),
              label: const Text('New Product'),
            )
          : null,
    );
  }
}
