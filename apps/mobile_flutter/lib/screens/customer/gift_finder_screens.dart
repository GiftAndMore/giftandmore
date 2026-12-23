import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:gifts_and_more/services/supabase_service.dart';
import 'package:gifts_and_more/widgets/smart_image.dart';

class GiftFinderRecipientScreen extends StatelessWidget {
  const GiftFinderRecipientScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Recipient')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Who is this gift for?',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 36),
            for (final sex in ['Male', 'Female', 'Other']) ...[
              FilledButton(
                onPressed: () => context.push(
                  '/gift-finder/purpose?sex=${Uri.encodeComponent(sex)}',
                ),
                child: Text(sex),
              ),
              const SizedBox(height: 12),
            ],
          ],
        ),
      ),
    );
  }
}

class GiftFinderPurposeScreen extends StatelessWidget {
  final String? sex;

  const GiftFinderPurposeScreen({super.key, this.sex});

  @override
  Widget build(BuildContext context) {
    const purposes = [
      'Birthday',
      'Valentine',
      'Office Guest',
      'Random Gift',
      'Other',
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Occasion')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              "What's the occasion?",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 36),
            for (final p in purposes) ...[
              FilledButton(
                onPressed: () => context.push(
                  '/gift-finder/budget?sex=${Uri.encodeComponent(sex ?? '')}&purpose=${Uri.encodeComponent(p)}',
                ),
                child: Text(p),
              ),
              const SizedBox(height: 12),
            ],
          ],
        ),
      ),
    );
  }
}

class GiftFinderBudgetScreen extends StatefulWidget {
  final String? sex;
  final String? purpose;

  const GiftFinderBudgetScreen({super.key, this.sex, this.purpose});

  @override
  State<GiftFinderBudgetScreen> createState() => _GiftFinderBudgetScreenState();
}

class _GiftFinderBudgetScreenState extends State<GiftFinderBudgetScreen> {
  final _budgetCtrl = TextEditingController(text: '50');

  @override
  void dispose() {
    _budgetCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Budget')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'What is your budget?',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 36),
            TextField(
              controller: _budgetCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(hintText: 'Enter amount in USD'),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => context.push(
                '/gift-finder/suggestions?sex=${Uri.encodeComponent(widget.sex ?? '')}&purpose=${Uri.encodeComponent(widget.purpose ?? '')}&budget=${Uri.encodeComponent(_budgetCtrl.text.trim())}',
              ),
              child: const Text('Find Gifts'),
            ),
          ],
        ),
      ),
    );
  }
}

class GiftFinderSuggestionsScreen extends StatefulWidget {
  final String? sex;
  final String? purpose;
  final String? budget;

  const GiftFinderSuggestionsScreen({
    super.key,
    this.sex,
    this.purpose,
    this.budget,
  });

  @override
  State<GiftFinderSuggestionsScreen> createState() =>
      _GiftFinderSuggestionsScreenState();
}

class _GiftFinderSuggestionsScreenState
    extends State<GiftFinderSuggestionsScreen> {
  List<Map<String, dynamic>> _products = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    final maxPrice = double.tryParse(widget.budget ?? '') ?? 1000;
    final client = SupabaseService.client;
    if (client != null) {
      try {
        final data = await client
            .from('products')
            .select('*')
            .lte('price', maxPrice)
            .limit(10);
        if (mounted) {
          setState(() {
            _products =
                data.map((e) => Map<String, dynamic>.from(e)).toList();
            _loading = false;
          });
          return;
        }
      } catch (_) {}
    }

    if (!mounted) return;
    setState(() {
      _products = [
        {
          'id': '1',
          'name': 'Cool Gadget',
          'price': 45,
          'image_urls': ['https://via.placeholder.com/150'],
        },
        {
          'id': '2',
          'name': 'Nice Scarf',
          'price': 30,
          'image_urls': ['https://via.placeholder.com/150'],
        },
      ];
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Suggestions')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                const Padding(
                  padding: EdgeInsets.all(14),
                  child: Text(
                    'We found these for you!',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                ),
                Expanded(
                  child: GridView.builder(
                    padding: const EdgeInsets.all(10),
                    itemCount: _products.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 0.85,
                    ),
                    itemBuilder: (_, i) {
                      final item = _products[i];
                      final urls = item['image_urls'] as List?;
                      return Card(
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => context.push('/product/${item['id']}'),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                child: SmartImage(
                                  url: urls != null && urls.isNotEmpty
                                      ? urls.first.toString()
                                      : 'https://via.placeholder.com/150',
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(10),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item['name']?.toString() ?? '',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold),
                                    ),
                                    Text(
                                      '\$${item['price']}',
                                      style: TextStyle(
                                          color: scheme.onSurfaceVariant),
                                    ),
                                  ],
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
