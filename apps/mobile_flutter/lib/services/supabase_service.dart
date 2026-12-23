import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:gifts_and_more/models/models.dart';

class SupabaseService {
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: String.fromEnvironment('SUPABASE_ANON_KEY'),
  );

  static bool _initialized = false;

  static bool get isConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  static bool get isReady => _initialized && isConfigured;

  static Future<void> initializeIfConfigured() async {
    if (!isConfigured || _initialized) return;
    await Supabase.initialize(
      url: supabaseUrl,
      publishableKey: supabaseAnonKey,
    );
    _initialized = true;
  }

  static SupabaseClient? get client {
    if (!isReady) return null;
    return Supabase.instance.client;
  }

  static List<String> _normalizeImageUrls(dynamic raw) {
    if (raw is! List) return const [];
    return raw
        .map((e) => e.toString().trim())
        .where((s) => s.isNotEmpty)
        .map((s) {
          if (s.startsWith('http://') ||
              s.startsWith('https://') ||
              s.startsWith('data:image')) {
            return s;
          }
          return s;
        })
        .toList();
  }

  static StoreProduct _mapDbProduct(Map<String, dynamic> row) {
    final name = row['name']?.toString() ?? 'Gift Item';
    final lower = name.toLowerCase();
    String category = 'General';
    if (lower.contains('rose') || lower.contains('flower')) {
      category = 'Valentine';
    } else if (lower.contains('wedding')) {
      category = 'Wedding';
    } else if (lower.contains('baby')) {
      category = 'Baby';
    } else if (lower.contains('chocolate') || lower.contains('hamper')) {
      category = 'Celebration';
    } else if (lower.contains('spa') || lower.contains('wellness')) {
      category = 'Thank You';
    } else if (lower.contains('watch') || lower.contains('wallet')) {
      category = 'Anniversary';
    } else if (lower.contains('birthday')) {
      category = 'Birthday';
    }

    String gender = 'Unisex';
    if (lower.contains('for her') || lower.contains('female')) {
      gender = 'Female';
    } else if (lower.contains('for him') ||
        lower.contains('male') ||
        lower.contains('men')) {
      gender = 'Male';
    }

    return StoreProduct(
      id: row['id']?.toString() ?? '',
      name: name,
      description: row['description']?.toString() ?? '',
      price: double.tryParse(row['price']?.toString() ?? '') ??
          ((row['price'] as num?)?.toDouble() ?? 0),
      images: _normalizeImageUrls(row['image_urls']),
      categories: [category],
      gender: gender,
      stock: 10,
      isActive: true,
    );
  }

  static Future<List<StoreProduct>?> fetchProducts() async {
    final c = client;
    if (c == null) return null;
    try {
      final rows = await c
          .from('products')
          .select('id, name, description, price, image_urls, created_at')
          .order('created_at', ascending: false);
      return rows
          .map((r) => _mapDbProduct(Map<String, dynamic>.from(r)))
          .toList();
    } catch (_) {
      return null;
    }
  }

  static Future<StoreProduct?> fetchProductById(String id) async {
    final c = client;
    if (c == null) return null;
    try {
      final row = await c
          .from('products')
          .select('id, name, description, price, image_urls, created_at')
          .eq('id', id)
          .maybeSingle();
      if (row == null) return null;
      return _mapDbProduct(Map<String, dynamic>.from(row));
    } catch (_) {
      return null;
    }
  }

  static Future<StoreProduct?> createProduct(StoreProduct product) async {
    final c = client;
    if (c == null) return null;
    try {
      final inserted = await c
          .from('products')
          .insert({
            'name': product.name,
            'description': product.description,
            'price': product.price,
            'image_urls': product.images,
          })
          .select('id, name, description, price, image_urls, created_at')
          .single();
      return _mapDbProduct(Map<String, dynamic>.from(inserted));
    } catch (_) {
      return null;
    }
  }

  static Future<StoreProduct?> updateProduct(StoreProduct product) async {
    final c = client;
    if (c == null) return null;
    try {
      final updated = await c
          .from('products')
          .update({
            'name': product.name,
            'description': product.description,
            'price': product.price,
            'image_urls': product.images,
          })
          .eq('id', product.id)
          .select('id, name, description, price, image_urls, created_at')
          .single();
      return _mapDbProduct(Map<String, dynamic>.from(updated));
    } catch (_) {
      return null;
    }
  }

  static Future<bool> deleteProduct(String id) async {
    final c = client;
    if (c == null) return false;
    try {
      await c.from('products').delete().eq('id', id);
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<List<OrderModel>?> fetchOrders() async {
    final c = client;
    if (c == null || c.auth.currentUser == null) return null;
    try {
      final rows = await c
          .from('orders')
          .select(
            'id, user_id, total_amount, status, payment_status, created_at, '
            'recipients(name, phone, email), '
            'order_addresses(address_line1, city, state, lga, address_text, notes), '
            'order_items(product_id, product_name_snapshot, quantity, unit_price, price_at_order)',
          )
          .order('created_at', ascending: false);

      return rows.map((raw) {
        final r = Map<String, dynamic>.from(raw);
        final recList = r['recipients'] as List?;
        final rec = (recList != null && recList.isNotEmpty)
            ? Map<String, dynamic>.from(recList.first as Map)
            : null;
        final addrList = r['order_addresses'] as List?;
        final addr = (addrList != null && addrList.isNotEmpty)
            ? Map<String, dynamic>.from(addrList.first as Map)
            : null;
        final itemsRaw = (r['order_items'] as List?) ?? const [];
        final items = itemsRaw.whereType<Map>().map((e) {
          final m = Map<String, dynamic>.from(e);
          final unit = double.tryParse(
                (m['unit_price'] ?? m['price_at_order'] ?? '0').toString(),
              ) ??
              0;
          return OrderItem(
            productId: m['product_id']?.toString() ?? '',
            productName: m['product_name_snapshot']?.toString() ?? 'Gift Item',
            quantity: (m['quantity'] as num?)?.toInt() ?? 1,
            price: unit,
            image: '',
          );
        }).toList();

        final addrText = addr?['address_text']?.toString();
        final composedAddr = [
          addr?['address_line1']?.toString(),
          addr?['city']?.toString(),
          addr?['lga']?.toString(),
          addr?['state']?.toString(),
        ].whereType<String>().where((s) => s.trim().isNotEmpty).join(', ');

        final createdAt =
            r['created_at']?.toString() ?? DateTime.now().toIso8601String();
        final status = r['status']?.toString() ?? 'placed';

        return OrderModel(
          id: r['id']?.toString() ?? '',
          userId: r['user_id']?.toString() ?? '',
          userName: rec?['name']?.toString() ?? 'Customer',
          items: items,
          totalAmount:
              double.tryParse(r['total_amount']?.toString() ?? '') ?? 0,
          status: status,
          createdAt: createdAt,
          shippingAddress: (addrText != null && addrText.isNotEmpty)
              ? addrText
              : composedAddr,
          recipientName: rec?['name']?.toString() ?? '',
          recipientPhone: rec?['phone']?.toString() ?? '',
          notes: addr?['notes']?.toString(),
          timeline: [
            OrderTimelineEvent(status: status, date: createdAt),
          ],
        );
      }).toList();
    } catch (_) {
      return null;
    }
  }

  static Future<OrderModel?> createOrder({
    required List<CartItem> items,
    required double totalAmount,
    required String recipientName,
    required String recipientEmail,
    required String recipientPhone,
    required String addressLine1,
    required String city,
    required String lga,
    required String state,
    String? notes,
  }) async {
    final c = client;
    final supaUser = c?.auth.currentUser;
    if (c == null || supaUser == null) return null;
    try {
      final orderRow = await c
          .from('orders')
          .insert({
            'user_id': supaUser.id,
            'total_amount': totalAmount,
            'status': 'placed',
            'payment_status': 'unpaid',
          })
          .select('id, created_at')
          .single();

      final orderId = orderRow['id'].toString();
      final createdAt =
          orderRow['created_at']?.toString() ?? DateTime.now().toIso8601String();

      await c.from('recipients').insert({
        'order_id': orderId,
        'name': recipientName,
        'email': recipientEmail,
        'phone': recipientPhone,
      });

      final fullAddress = '$addressLine1, $city, $lga, $state';
      await c.from('order_addresses').insert({
        'order_id': orderId,
        'address_line1': addressLine1,
        'city': city,
        'lga': lga,
        'state': state,
        'address_text': fullAddress,
        if (notes != null && notes.isNotEmpty) 'notes': notes,
      });

      if (items.isNotEmpty) {
        await c.from('order_items').insert(
              items
                  .map((i) => {
                        'order_id': orderId,
                        'product_id': i.productId,
                        'product_name_snapshot': i.name,
                        'quantity': i.quantity,
                        'unit_price': i.price,
                        'price_at_order': i.price,
                        'total_price': i.price * i.quantity,
                        if (i.color != null) 'color': i.color,
                        if (i.size != null) 'size': i.size,
                      })
                  .toList(),
            );
      }

      return OrderModel(
        id: orderId,
        userId: supaUser.id,
        userName: supaUser.userMetadata?['full_name']?.toString() ??
            supaUser.email ??
            'Customer',
        items: items
            .map((i) => OrderItem(
                  productId: i.productId,
                  productName: i.name,
                  quantity: i.quantity,
                  price: i.price,
                  image: i.image ?? '',
                ))
            .toList(),
        totalAmount: totalAmount,
        status: 'placed',
        createdAt: createdAt,
        shippingAddress: fullAddress,
        recipientName: recipientName,
        recipientPhone: recipientPhone,
        notes: notes,
        timeline: [OrderTimelineEvent(status: 'placed', date: createdAt)],
      );
    } catch (_) {
      return null;
    }
  }

  static Future<bool> updateOrderStatus(String id, String status) async {
    final c = client;
    if (c == null || c.auth.currentUser == null) return false;
    try {
      await c.from('orders').update({'status': status}).eq('id', id);
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<AppUser?> fetchProfile(User authUser) async {
    final c = client;
    if (c == null) return null;
    try {
      final row = await c
          .from('profiles')
          .select('id, full_name, phone, role, created_at')
          .eq('id', authUser.id)
          .maybeSingle();

      final roleStr = row?['role']?.toString();
      final fullName = row?['full_name']?.toString() ??
          authUser.userMetadata?['full_name']?.toString() ??
          authUser.email?.split('@').first ??
          'User';

      return AppUser(
        id: authUser.id,
        email: authUser.email ?? '',
        fullName: fullName,
        role: UserRole.fromString(roleStr),
        createdAt: row?['created_at']?.toString() ?? authUser.createdAt,
        assistantTasks:
            roleStr == 'assistant' ? AssistantTasks.all : const [],
        assistantEnabled: true,
      );
    } catch (_) {
      return AppUser(
        id: authUser.id,
        email: authUser.email ?? '',
        fullName: authUser.userMetadata?['full_name']?.toString() ??
            authUser.email?.split('@').first ??
            'User',
        role: UserRole.user,
        createdAt: authUser.createdAt,
      );
    }
  }
}
