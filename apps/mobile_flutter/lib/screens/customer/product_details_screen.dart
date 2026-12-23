import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:gifts_and_more/data/catalog_data.dart';
import 'package:gifts_and_more/models/models.dart';
import 'package:gifts_and_more/providers/cart_provider.dart';
import 'package:gifts_and_more/services/formatters.dart';
import 'package:gifts_and_more/services/supabase_service.dart';
import 'package:gifts_and_more/widgets/smart_image.dart';

class ProductDetailsScreen extends StatefulWidget {
  final String id;

  const ProductDetailsScreen({super.key, required this.id});

  @override
  State<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends State<ProductDetailsScreen> {
  final _pageController = PageController();
  CatalogProduct? _product;
  late String _selectedColor;
  late String _selectedSize;
  int _quantity = 1;
  int _activeSlide = 0;
  bool _added = false;
  bool _loadingRemote = false;

  @override
  void initState() {
    super.initState();
    _product = CatalogData.getById(widget.id);
    if (_product != null) {
      _selectedColor =
          _product!.colors.isNotEmpty ? _product!.colors.first : '';
      _selectedSize = _product!.sizes.isNotEmpty ? _product!.sizes.first : '';
    } else {
      _selectedColor = '';
      _selectedSize = '';
      _loadRemoteProduct();
    }
  }

  Future<void> _loadRemoteProduct() async {
    setState(() => _loadingRemote = true);
    final remote = await SupabaseService.fetchProductById(widget.id);
    if (!mounted) return;
    if (remote != null) {
      setState(() {
        _product = CatalogProduct(
          id: remote.id,
          title: remote.name,
          category: remote.categories.isNotEmpty
              ? remote.categories.first
              : 'General',
          price: remote.price,
          gender: remote.gender,
          description: remote.description,
          media: remote.images
              .map((u) => CatalogMedia(type: 'image', url: u))
              .toList(),
          colors: remote.colors.isNotEmpty ? remote.colors : const ['Default'],
          sizes: remote.sizes.isNotEmpty ? remote.sizes : const ['Free Size'],
        );
        _selectedColor = _product!.colors.first;
        _selectedSize = _product!.sizes.first;
        _loadingRemote = false;
      });
    } else {
      setState(() => _loadingRemote = false);
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final product = _product;

    if (_loadingRemote) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (product == null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Product not found'),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => context.go('/gift'),
                child: const Text('Go Back'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.canPop() ? context.pop() : context.go('/gift'),
        ),
        centerTitle: true,
        title: const Text('Details', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 110),
        children: [
          SizedBox(
            height: 330,
            child: Stack(
              alignment: Alignment.bottomCenter,
              children: [
                PageView.builder(
                  controller: _pageController,
                  itemCount: product.media.length,
                  onPageChanged: (i) => setState(() => _activeSlide = i),
                  itemBuilder: (_, i) {
                    final item = product.media[i];
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      child: item.type == 'image'
                          ? SmartImage(
                              url: item.url,
                              borderRadius: BorderRadius.circular(28),
                            )
                          : Container(
                              decoration: BoxDecoration(
                                color: scheme.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(28),
                              ),
                              alignment: Alignment.center,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.play_circle_fill,
                                      size: 56, color: scheme.primary),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Video Preview Available',
                                    style: TextStyle(
                                        color: scheme.onSurfaceVariant),
                                  ),
                                ],
                              ),
                            ),
                    );
                  },
                ),
                Positioned(
                  bottom: 22,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(product.media.length, (i) {
                      final active = i == _activeSlide;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: active ? 20 : 8,
                        height: 8,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          color: active
                              ? scheme.primary
                              : scheme.outlineVariant,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      );
                    }),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        product.title,
                        style: theme.textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      formatNaira(product.price),
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: scheme.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  product.description,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.45,
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Divider(),
                ),
                Text(
                  'Color',
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: product.colors.map((c) {
                    final selected = _selectedColor == c;
                    return ChoiceChip(
                      label: Text(c),
                      selected: selected,
                      selectedColor: scheme.primary,
                      labelStyle: TextStyle(
                        color: selected ? Colors.white : scheme.onSurface,
                      ),
                      onSelected: (_) => setState(() => _selectedColor = c),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),
                Text(
                  'Size',
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: product.sizes.map((s) {
                    final selected = _selectedSize == s;
                    return ChoiceChip(
                      label: Text(s),
                      selected: selected,
                      selectedColor: scheme.primary,
                      labelStyle: TextStyle(
                        color: selected ? Colors.white : scheme.onSurface,
                      ),
                      onSelected: (_) => setState(() => _selectedSize = s),
                    );
                  }).toList(),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Divider(),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Quantity',
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.remove, size: 20),
                            onPressed: () => setState(
                                () => _quantity = _quantity > 1 ? _quantity - 1 : 1),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: Text(
                              '$_quantity',
                              style: theme.textTheme.titleMedium,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.add, size: 20),
                            onPressed: () => setState(() => _quantity++),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Divider(),
                ),
                Text(
                  'Reviews',
                  style: theme.textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                for (var i = 0; i < 2; i++) ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Happy Customer',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                              Row(
                                children: List.generate(
                                  5,
                                  (_) => const Icon(Icons.star,
                                      size: 14, color: Color(0xFFF59E0B)),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Truly a wonderful gift! The packaging was exquisite and arrived right on time.',
                            style: TextStyle(color: scheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (i == 0) const SizedBox(height: 12),
                ],
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: EdgeInsets.fromLTRB(
          20,
          14,
          20,
          14 + MediaQuery.paddingOf(context).bottom,
        ),
        decoration: BoxDecoration(
          color: scheme.surface,
          border: Border(top: BorderSide(color: scheme.outlineVariant)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 10,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        child: !_added
            ? FilledButton(
                onPressed: () {
                  context.read<CartProvider>().addToCart(CartItem(
                        productId: product.id,
                        name: product.title,
                        price: product.price,
                        quantity: _quantity,
                        image: product.media.isNotEmpty
                            ? product.media.first.url
                            : null,
                        color: _selectedColor,
                        size: _selectedSize,
                      ));
                  setState(() => _added = true);
                },
                child: Text(
                    'Add to Cart  ${formatNaira(product.price * _quantity)}'),
              )
            : Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => context.go('/gift'),
                      child: const Text('Continue Shopping'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => context.push('/checkout'),
                      child: const Text('View Cart'),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
