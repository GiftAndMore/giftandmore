import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:gifts_and_more/data/catalog_data.dart';
import 'package:gifts_and_more/models/models.dart';
import 'package:gifts_and_more/providers/cart_provider.dart';
import 'package:gifts_and_more/services/formatters.dart';
import 'package:gifts_and_more/services/supabase_service.dart';
import 'package:gifts_and_more/widgets/curved_header.dart';
import 'package:gifts_and_more/widgets/smart_image.dart';

const List<String> _categories = [
  'All',
  'Wedding',
  'Birthday',
  'Valentine',
  'Anniversary',
  'Celebration',
  'Baby',
  'Thank You',
  'Baby Shower',
];

const List<String> _genders = ['All', 'Male', 'Female', 'Unisex'];

class GiftScreen extends StatefulWidget {
  final String? initialCategory;
  final String? initialQuery;

  const GiftScreen({super.key, this.initialCategory, this.initialQuery});

  @override
  State<GiftScreen> createState() => _GiftScreenState();
}

class _GiftScreenState extends State<GiftScreen> {
  final _searchCtrl = TextEditingController();
  late String _selectedCategory;
  String _selectedGender = 'All';
  String? _priceOrder; // 'asc' | 'desc' | null
  String _searchQuery = '';
  List<CatalogProduct> _liveCatalog = const [];

  @override
  void initState() {
    super.initState();
    _selectedCategory =
        (widget.initialCategory != null && widget.initialCategory!.isNotEmpty)
            ? widget.initialCategory!
            : 'All';
    _searchQuery = widget.initialQuery ?? '';
    _searchCtrl.text = _searchQuery;
    _loadLiveProducts();
  }

  Future<void> _loadLiveProducts() async {
    final rows = await SupabaseService.fetchProducts();
    if (!mounted || rows == null || rows.isEmpty) return;
    setState(() {
      _liveCatalog = rows
          .map((r) => CatalogProduct(
                id: r.id,
                title: r.name,
                category:
                    r.categories.isNotEmpty ? r.categories.first : 'General',
                price: r.price,
                gender: r.gender,
                description: r.description,
                media: r.images
                    .map((u) => CatalogMedia(type: 'image', url: u))
                    .toList(),
                colors: r.colors.isNotEmpty ? r.colors : const ['Default'],
                sizes: r.sizes.isNotEmpty ? r.sizes : const ['Free Size'],
              ))
          .toList();
    });
  }

  @override
  void didUpdateWidget(covariant GiftScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialCategory != oldWidget.initialCategory &&
        widget.initialCategory != null &&
        widget.initialCategory!.isNotEmpty) {
      setState(() => _selectedCategory = widget.initialCategory!);
    }
    if (widget.initialQuery != oldWidget.initialQuery &&
        widget.initialQuery != null) {
      setState(() {
        _searchQuery = widget.initialQuery!;
        _searchCtrl.text = _searchQuery;
      });
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final cart = context.watch<CartProvider>();

    final q = _searchQuery.trim().toLowerCase();
    final source =
        _liveCatalog.isNotEmpty ? _liveCatalog : CatalogData.allProducts;
    final filtered = source.where((p) {
      final matchCat = _selectedCategory == 'All' ||
          p.category == _selectedCategory ||
          (_selectedCategory == 'Wedding' && p.category == 'Anniversary');
      final matchGender =
          _selectedGender == 'All' || p.gender == _selectedGender;
      final matchSearch = q.isEmpty ||
          p.title.toLowerCase().contains(q) ||
          p.category.toLowerCase().contains(q);
      return matchCat && matchGender && matchSearch;
    }).toList();

    if (_priceOrder == 'asc') {
      filtered.sort((a, b) => a.price.compareTo(b.price));
    } else if (_priceOrder == 'desc') {
      filtered.sort((a, b) => b.price.compareTo(a.price));
    }

    final hasFilters =
        q.isNotEmpty || _selectedCategory != 'All' || _selectedGender != 'All';

    return Scaffold(
      body: Column(
        children: [
          CurvedHeader(
            radius: 20,
            padding: const EdgeInsets.fromLTRB(20, 12, 12, 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Shop Gifts',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                Row(
                  children: [
                    PopupMenuButton<String>(
                      icon: Icon(
                        _priceOrder == 'asc'
                            ? Icons.arrow_upward
                            : _priceOrder == 'desc'
                                ? Icons.arrow_downward
                                : Icons.sort,
                        color: Colors.white,
                      ),
                      onSelected: (v) {
                        setState(() => _priceOrder = v == 'reset' ? null : v);
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                            value: 'asc', child: Text('Price: Low to High')),
                        PopupMenuItem(
                            value: 'desc', child: Text('Price: High to Low')),
                        PopupMenuDivider(),
                        PopupMenuItem(
                            value: 'reset', child: Text('Reset Sort')),
                      ],
                    ),
                    Stack(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.shopping_cart_outlined,
                              color: Colors.white, size: 26),
                          onPressed: () => context.push('/checkout'),
                        ),
                        if (cart.cartCount > 0)
                          Positioned(
                            right: 6,
                            top: 6,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 5, vertical: 1),
                              decoration: const BoxDecoration(
                                color: Color(0xFFF59E0B),
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                '${cart.cartCount}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _searchQuery = v),
              decoration: InputDecoration(
                hintText: 'Search gifts...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final cat = _categories[i];
                final selected = _selectedCategory == cat;
                return ChoiceChip(
                  label: Text(cat),
                  selected: selected,
                  selectedColor: scheme.primary,
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : scheme.onSurface,
                  ),
                  onSelected: (_) => setState(() => _selectedCategory = cat),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
            child: Row(
              children: [
                Text(
                  'Filter:',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 8),
                PopupMenuButton<String>(
                  onSelected: (g) => setState(() => _selectedGender = g),
                  itemBuilder: (_) => _genders
                      .map((g) => PopupMenuItem(value: g, child: Text(g)))
                      .toList(),
                  child: Chip(
                    avatar: const Icon(Icons.keyboard_arrow_down, size: 18),
                    label: Text(_selectedGender),
                  ),
                ),
                const Spacer(),
                if (hasFilters) ...[
                  Text(
                    '${filtered.length} ${filtered.length == 1 ? 'item' : 'items'}',
                    style: theme.textTheme.labelMedium
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                  TextButton(
                    onPressed: () {
                      _searchCtrl.clear();
                      setState(() {
                        _searchQuery = '';
                        _selectedCategory = 'All';
                        _selectedGender = 'All';
                      });
                    },
                    child: const Text('Clear'),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.search_off,
                            size: 56, color: scheme.onSurfaceVariant),
                        const SizedBox(height: 8),
                        Text(
                          _searchQuery.isNotEmpty
                              ? 'No results found for "$_searchQuery"'
                              : 'No gifts found in this category',
                          style: TextStyle(color: scheme.onSurfaceVariant),
                        ),
                        TextButton(
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() {
                              _searchQuery = '';
                              _selectedCategory = 'All';
                              _selectedGender = 'All';
                            });
                          },
                          child: const Text('Clear all filters'),
                        ),
                      ],
                    ),
                  )
                : GridView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 80),
                    itemCount: filtered.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.68,
                    ),
                    itemBuilder: (_, i) {
                      final p = filtered[i];
                      return Card(
                        clipBehavior: Clip.antiAlias,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: InkWell(
                          onTap: () =>
                              context.push('/product-details?id=${p.id}'),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              SmartImage(
                                url: p.media.isNotEmpty ? p.media.first.url : '',
                                height: 120,
                                width: double.infinity,
                              ),
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.all(8),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        p.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            p.category,
                                            style: theme.textTheme.bodySmall
                                                ?.copyWith(
                                                    color: scheme
                                                        .onSurfaceVariant),
                                          ),
                                          Text(
                                            p.gender,
                                            style: theme.textTheme.bodySmall
                                                ?.copyWith(
                                                    color: scheme
                                                        .onSurfaceVariant),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        formatNaira(p.price),
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                          color: scheme.primary,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const Spacer(),
                                      SizedBox(
                                        width: double.infinity,
                                        child: FilledButton(
                                          style: FilledButton.styleFrom(
                                            minimumSize: const Size(0, 36),
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 8),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                          ),
                                          onPressed: () {
                                            cart.addToCart(CartItem(
                                              productId: p.id,
                                              name: p.title,
                                              price: p.price,
                                              quantity: 1,
                                              image: p.media.isNotEmpty
                                                  ? p.media.first.url
                                                  : null,
                                              color: p.colors.isNotEmpty
                                                  ? p.colors.first
                                                  : null,
                                              size: p.sizes.isNotEmpty
                                                  ? p.sizes.first
                                                  : null,
                                            ));
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                    '${p.title} added to cart'),
                                                duration:
                                                    const Duration(seconds: 1),
                                              ),
                                            );
                                          },
                                          child: const Text(
                                            'Add to Cart',
                                            style: TextStyle(fontSize: 12),
                                          ),
                                        ),
                                      ),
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
        ],
      ),
    );
  }
}
