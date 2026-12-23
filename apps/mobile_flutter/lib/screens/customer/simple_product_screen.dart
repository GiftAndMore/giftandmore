import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:gifts_and_more/services/supabase_service.dart';
import 'package:gifts_and_more/widgets/smart_image.dart';

class SimpleProductScreen extends StatefulWidget {
  final String id;

  const SimpleProductScreen({super.key, required this.id});

  @override
  State<SimpleProductScreen> createState() => _SimpleProductScreenState();
}

class _SimpleProductScreenState extends State<SimpleProductScreen> {
  Map<String, dynamic>? _product;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    final client = SupabaseService.client;
    if (client != null) {
      try {
        final data = await client
            .from('products')
            .select('*')
            .eq('id', widget.id)
            .maybeSingle();
        if (data != null && mounted) {
          setState(() => _product = Map<String, dynamic>.from(data));
          return;
        }
      } catch (_) {}
    }

    if (!mounted) return;
    setState(() {
      _product = {
        'id': widget.id,
        'name': 'Cool Gadget',
        'description': 'A very cool gadget for everyone.',
        'price': 45,
        'image_urls': ['https://via.placeholder.com/300'],
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final p = _product;

    return Scaffold(
      appBar: AppBar(title: const Text('Product')),
      body: p == null
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SmartImage(
                    url: (p['image_urls'] as List?)?.isNotEmpty == true
                        ? p['image_urls'][0].toString()
                        : null,
                    height: 250,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    p['name']?.toString() ?? '',
                    style: theme.textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '\$${p['price']}',
                    style: theme.textTheme.titleLarge
                        ?.copyWith(color: scheme.primary),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    p['description']?.toString() ?? '',
                    style: theme.textTheme.bodyLarge
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 30),
                  FilledButton(
                    onPressed: () =>
                        context.push('/checkout/send-gift?productId=${p['id']}'),
                    child: const Text('Send as Gift'),
                  ),
                ],
              ),
            ),
    );
  }
}
