import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:gifts_and_more/data/catalog_data.dart';
import 'package:gifts_and_more/models/models.dart';
import 'package:gifts_and_more/services/formatters.dart';
import 'package:gifts_and_more/services/supabase_service.dart';
import 'package:gifts_and_more/widgets/curved_header.dart';
import 'package:gifts_and_more/widgets/smart_image.dart';

class _HomeBanner {
  final String id;
  final String title;
  final String subtitle;
  final List<Color> colors;

  const _HomeBanner({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.colors,
  });
}

class _FeaturedItem {
  final String id;
  final String title;
  final String price;
  final String image;

  const _FeaturedItem({
    required this.id,
    required this.title,
    required this.price,
    required this.image,
  });
}

const List<String> _purposes = [
  'Wedding',
  'Birthday',
  'Valentine',
  'Anniversary',
  'Celebration',
  'Thank You',
  'Baby Shower',
];

const List<_HomeBanner> _banners = [
  _HomeBanner(
    id: '1',
    title: "Valentine's Special",
    subtitle: 'Curated romantic sets',
    colors: [Color(0xFFFF4B6E), Color(0xFFFF8E9E)],
  ),
  _HomeBanner(
    id: '2',
    title: 'Wedding Packages',
    subtitle: 'Elegant gifts for the couple',
    colors: [Color(0xFF6D28D9), Color(0xFF9333EA)],
  ),
  _HomeBanner(
    id: '3',
    title: 'Birthday Bash',
    subtitle: 'Fun gifts for everyone',
    colors: [Color(0xFFF59E0B), Color(0xFFFCD34D)],
  ),
];

const List<_FeaturedItem> _featured = [
  _FeaturedItem(
    id: '1',
    title: 'Luxury Flower Box',
    price: '₦35,000',
    image: 'https://via.placeholder.com/150',
  ),
  _FeaturedItem(
    id: '2',
    title: 'Office Set',
    price: '₦18,500',
    image: 'https://via.placeholder.com/150',
  ),
  _FeaturedItem(
    id: '3',
    title: 'Chocolate Hamper',
    price: '₦25,000',
    image: 'https://via.placeholder.com/150',
  ),
  _FeaturedItem(
    id: '4',
    title: 'Watch & Wallet',
    price: '₦45,000',
    image: 'https://via.placeholder.com/150',
  ),
  _FeaturedItem(
    id: '5',
    title: 'Spa Day Kit',
    price: '₦30,000',
    image: 'https://via.placeholder.com/150',
  ),
  _FeaturedItem(
    id: '6',
    title: 'Gourmet Wine Box',
    price: '₦55,000',
    image: 'https://via.placeholder.com/150',
  ),
];

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _searchCtrl = TextEditingController();
  final _bannerController = PageController(viewportFraction: 0.8);
  Timer? _autoSlideTimer;
  int _bannerIndex = 0;
  String _query = '';
  List<StoreProduct> _liveProducts = const [];

  @override
  void initState() {
    super.initState();
    _loadLiveProducts();
    _autoSlideTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!_bannerController.hasClients) return;
      _bannerIndex = (_bannerIndex + 1) % _banners.length;
      _bannerController.animateToPage(
        _bannerIndex,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    });
  }

  Future<void> _loadLiveProducts() async {
    final rows = await SupabaseService.fetchProducts();
    if (!mounted || rows == null || rows.isEmpty) return;
    setState(() => _liveProducts = rows);
  }

  @override
  void dispose() {
    _autoSlideTimer?.cancel();
    _bannerController.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openSearchInGift() {
    final trimmed = _query.trim();
    if (trimmed.isNotEmpty) {
      context.go('/gift?q=${Uri.encodeComponent(trimmed)}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final trimmed = _query.trim().toLowerCase();
    final searchPool = _liveProducts.isNotEmpty
        ? _liveProducts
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
            .toList()
        : CatalogData.allProducts;
    final liveResults = trimmed.isEmpty
        ? const <CatalogProduct>[]
        : searchPool
            .where((p) =>
                p.title.toLowerCase().contains(trimmed) ||
                p.category.toLowerCase().contains(trimmed))
            .take(10)
            .toList();

    return Scaffold(
      body: Column(
        children: [
          CurvedHeader(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Hello, User',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'Find the perfect gift',
                          style: TextStyle(color: Colors.white70, fontSize: 14),
                        ),
                      ],
                    ),
                    IconButton(
                      icon: const Icon(Icons.notifications_outlined,
                          color: Colors.white),
                      onPressed: () => context.push('/notifications'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _searchCtrl,
                  onChanged: (v) => setState(() => _query = v),
                  onSubmitted: (_) => _openSearchInGift(),
                  style: const TextStyle(color: Colors.black87),
                  decoration: InputDecoration(
                    hintText: 'Search for gifts...',
                    hintStyle: const TextStyle(color: Colors.black54),
                    prefixIcon: IconButton(
                      icon: const Icon(Icons.search, color: Colors.black87),
                      onPressed: _openSearchInGift,
                    ),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close,
                                color: Colors.black54, size: 20),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _query = '');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(vertical: 0),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: 96),
              children: [
                if (trimmed.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
                    child: Text(
                      'Search Results',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  if (liveResults.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Center(
                        child: Text(
                          'No results found for "$_query"',
                          style: TextStyle(color: scheme.onSurfaceVariant),
                        ),
                      ),
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: liveResults.length,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: 0.95,
                        ),
                        itemBuilder: (_, i) {
                          final item = liveResults[i];
                          return _ProductMiniCard(
                            title: item.title,
                            priceText: formatNaira(item.price),
                            imageUrl:
                                item.media.isNotEmpty ? item.media.first.url : '',
                            onTap: () => context.push(
                                '/product-details?id=${Uri.encodeComponent(item.id)}'),
                          );
                        },
                      ),
                    ),
                ] else ...[
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 148,
                    child: PageView.builder(
                      controller: _bannerController,
                      padEnds: false,
                      itemCount: _banners.length,
                      onPageChanged: (i) => _bannerIndex = i,
                      itemBuilder: (_, i) {
                        final b = _banners[i];
                        return Padding(
                          padding: EdgeInsets.only(
                            left: i == 0 ? 16 : 6,
                            right: i == _banners.length - 1 ? 16 : 6,
                          ),
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: b.colors,
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  b.title,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  b.subtitle,
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                FilledButton(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: Colors.white,
                                    foregroundColor: b.colors.first,
                                    minimumSize: const Size(0, 38),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                  onPressed: () => context.push(
                                    '/package-details?id=${b.id}&title=${Uri.encodeComponent(b.title)}',
                                  ),
                                  child: const Text('Order Now'),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 24),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      'Shop by Purpose',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 42,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: _purposes.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (_, i) {
                        final p = _purposes[i];
                        return ActionChip(
                          label: Text(
                            p,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          onPressed: () => context.go(
                            '/gift?category=${Uri.encodeComponent(p)}',
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 24),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Card(
                      color: theme.brightness == Brightness.dark
                          ? const Color(0xFF4C1D95)
                          : scheme.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () => context.push('/custom-request'),
                        child: const Padding(
                          padding: EdgeInsets.all(20),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      "Don't know what to order?",
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    SizedBox(height: 4),
                                    Text(
                                      'Create a custom request & get quotes.',
                                      style: TextStyle(
                                        color: Colors.white70,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(width: 12),
                              Icon(Icons.auto_awesome,
                                  color: Colors.white, size: 38),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      'Featured Gifts',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _liveProducts.isNotEmpty
                          ? _liveProducts.length
                          : _featured.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: 0.98,
                      ),
                      itemBuilder: (_, i) {
                        if (_liveProducts.isNotEmpty) {
                          final item = _liveProducts[i];
                          return _ProductMiniCard(
                            title: item.name,
                            priceText: formatNaira(item.price),
                            imageUrl:
                                item.images.isNotEmpty ? item.images.first : '',
                            onTap: () => context.push(
                                '/product-details?id=${Uri.encodeComponent(item.id)}'),
                          );
                        }
                        final item = _featured[i];
                        return _ProductMiniCard(
                          title: item.title,
                          priceText: item.price,
                          imageUrl: item.image,
                          onTap: () =>
                              context.push('/product-details?id=${item.id}'),
                        );
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: theme.brightness == Brightness.dark
            ? const Color(0xFF6D28D9)
            : scheme.primary,
        foregroundColor: Colors.white,
        onPressed: () => context.push('/chat'),
        child: const Icon(Icons.chat_bubble_outline_rounded),
      ),
    );
  }
}

class _ProductMiniCard extends StatelessWidget {
  final String title;
  final String priceText;
  final String imageUrl;
  final VoidCallback onTap;

  const _ProductMiniCard({
    required this.title,
    required this.priceText,
    required this.imageUrl,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: SmartImage(url: imageUrl, width: double.infinity),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    priceText,
                    style: TextStyle(
                      color: scheme.primary,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
