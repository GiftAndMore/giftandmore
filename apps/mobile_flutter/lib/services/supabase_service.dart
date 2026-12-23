import 'dart:typed_data';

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

  static AppUser _mapDbProfile(Map<String, dynamic> row, {User? authUser}) {
    final roleStr = row['role']?.toString();
    final tasksRaw = row['assistant_tasks'];
    final email = row['email']?.toString() ?? authUser?.email ?? '';
    final fullName = row['full_name']?.toString() ??
        authUser?.userMetadata?['full_name']?.toString() ??
        (email.contains('@') ? email.split('@').first : 'User');

    return AppUser(
      id: row['id']?.toString() ?? authUser?.id ?? '',
      email: email,
      fullName: fullName,
      role: UserRole.fromString(roleStr),
      avatar: row['avatar_url']?.toString(),
      isBanned: row['is_banned'] == true,
      createdAt: row['created_at']?.toString() ??
          authUser?.createdAt ??
          DateTime.now().toIso8601String(),
      assistantTasks: tasksRaw is List
          ? tasksRaw.map((e) => e.toString()).toList()
          : const [],
      assistantStatus: row['status']?.toString() ?? 'offline',
      lastActive: row['updated_at']?.toString(),
      assistantEnabled: row['assistant_enabled'] == true,
    );
  }

  static OrderModel _mapDbOrder(
    Map<String, dynamic> r, {
    Map<String, String>? userNames,
  }) {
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

    final eventsRaw = (r['order_status_events'] as List?) ?? const [];
    final createdAt =
        r['created_at']?.toString() ?? DateTime.now().toIso8601String();
    final status = r['status']?.toString() ?? 'placed';
    final timeline = eventsRaw.isEmpty
        ? [OrderTimelineEvent(status: status, date: createdAt)]
        : (eventsRaw.whereType<Map>().map((e) {
            final m = Map<String, dynamic>.from(e);
            return OrderTimelineEvent(
              status: m['status']?.toString() ?? status,
              date: m['created_at']?.toString() ?? createdAt,
              note: m['note']?.toString(),
            );
          }).toList()
          ..sort((a, b) => a.date.compareTo(b.date)));

    final addrText = addr?['address_text']?.toString();
    final composedAddr = [
      addr?['address_line1']?.toString(),
      addr?['city']?.toString(),
      addr?['lga']?.toString(),
      addr?['state']?.toString(),
    ].whereType<String>().where((s) => s.trim().isNotEmpty).join(', ');

    final userId = r['user_id']?.toString() ?? '';
    final customerName = userNames?[userId] ??
        rec?['name']?.toString() ??
        'Customer';

    return OrderModel(
      id: r['id']?.toString() ?? '',
      userId: userId,
      userName: customerName,
      items: items,
      totalAmount: double.tryParse(r['total_amount']?.toString() ?? '') ?? 0,
      status: status,
      createdAt: createdAt,
      shippingAddress:
          (addrText != null && addrText.isNotEmpty) ? addrText : composedAddr,
      recipientName: rec?['name']?.toString() ?? '',
      recipientPhone: rec?['phone']?.toString() ?? '',
      notes: addr?['notes']?.toString() ?? r['special_note']?.toString(),
      timeline: timeline,
    );
  }

  static BannerModel _mapDbBanner(Map<String, dynamic> row) {
    return BannerModel(
      id: row['id']?.toString() ?? '',
      title: row['title']?.toString() ?? '',
      subtitle: row['subtitle']?.toString() ?? '',
      image: row['image_url']?.toString() ?? '',
      ctaLink: row['cta_link']?.toString(),
      linkTarget: row['link_target']?.toString(),
      isActive: row['is_active'] != false,
      sortOrder: (row['sort_order'] as num?)?.toInt() ?? 0,
    );
  }

  static Future<String?> uploadStoreImage(
    Uint8List bytes, {
    required String folder,
    String ext = 'jpg',
    String contentType = 'image/jpeg',
  }) async {
    final c = client;
    if (c == null || c.auth.currentUser == null) return null;
    try {
      final path =
          '$folder/${DateTime.now().millisecondsSinceEpoch}_${c.auth.currentUser!.id}.$ext';
      await c.storage.from('store-media').uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(contentType: contentType, upsert: false),
          );
      return c.storage.from('store-media').getPublicUrl(path);
    } catch (_) {
      return null;
    }
  }

  // -------------------- PRODUCTS --------------------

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
  }

  static Future<StoreProduct?> updateProduct(StoreProduct product) async {
    final c = client;
    if (c == null) return null;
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
  }

  static Future<bool> deleteProduct(String id) async {
    final c = client;
    if (c == null) return false;
    await c.from('products').delete().eq('id', id);
    return true;
  }

  // -------------------- BANNERS --------------------

  static Future<List<BannerModel>?> fetchBanners() async {
    final c = client;
    if (c == null) return null;
    try {
      final rows = await c
          .from('banners')
          .select(
              'id, title, subtitle, image_url, link_target, cta_link, is_active, sort_order, created_at')
          .order('sort_order', ascending: true)
          .order('created_at', ascending: false);
      return rows
          .map((r) => _mapDbBanner(Map<String, dynamic>.from(r)))
          .toList();
    } catch (_) {
      return null;
    }
  }

  static Future<BannerModel?> fetchBannerById(String id) async {
    final c = client;
    if (c == null) return null;
    try {
      final row = await c
          .from('banners')
          .select(
              'id, title, subtitle, image_url, link_target, cta_link, is_active, sort_order, created_at')
          .eq('id', id)
          .maybeSingle();
      if (row == null) return null;
      return _mapDbBanner(Map<String, dynamic>.from(row));
    } catch (_) {
      return null;
    }
  }

  static Future<BannerModel> createBanner(BannerModel banner) async {
    final c = client!;
    final inserted = await c
        .from('banners')
        .insert({
          'title': banner.title,
          'subtitle': banner.subtitle,
          'image_url': banner.image,
          'link_target': banner.linkTarget,
          'cta_link': banner.ctaLink,
          'is_active': banner.isActive,
          'sort_order': banner.sortOrder,
        })
        .select(
            'id, title, subtitle, image_url, link_target, cta_link, is_active, sort_order, created_at')
        .single();
    return _mapDbBanner(Map<String, dynamic>.from(inserted));
  }

  static Future<BannerModel> updateBanner(BannerModel banner) async {
    final c = client!;
    final updated = await c
        .from('banners')
        .update({
          'title': banner.title,
          'subtitle': banner.subtitle,
          'image_url': banner.image,
          'link_target': banner.linkTarget,
          'cta_link': banner.ctaLink,
          'is_active': banner.isActive,
          'sort_order': banner.sortOrder,
        })
        .eq('id', banner.id)
        .select(
            'id, title, subtitle, image_url, link_target, cta_link, is_active, sort_order, created_at')
        .single();
    return _mapDbBanner(Map<String, dynamic>.from(updated));
  }

  static Future<void> deleteBanner(String id) async {
    final c = client!;
    await c.from('banners').delete().eq('id', id);
  }

  // -------------------- ORDERS --------------------

  static Future<List<OrderModel>?> fetchOrders() async {
    final c = client;
    if (c == null || c.auth.currentUser == null) return null;
    try {
      final rows = await c
          .from('orders')
          .select(
            'id, user_id, total_amount, status, payment_status, special_note, created_at, '
            'recipients(name, phone, email), '
            'order_addresses(address_line1, city, state, lga, address_text, notes), '
            'order_items(product_id, product_name_snapshot, quantity, unit_price, price_at_order), '
            'order_status_events(status, note, created_at)',
          )
          .order('created_at', ascending: false);

      return rows
          .map((raw) => _mapDbOrder(Map<String, dynamic>.from(raw)))
          .toList();
    } catch (_) {
      return null;
    }
  }

  static Future<OrderModel?> fetchOrderById(String id) async {
    final c = client;
    if (c == null || c.auth.currentUser == null) return null;
    try {
      final row = await c
          .from('orders')
          .select(
            'id, user_id, total_amount, status, payment_status, special_note, created_at, '
            'recipients(name, phone, email), '
            'order_addresses(address_line1, city, state, lga, address_text, notes), '
            'order_items(product_id, product_name_snapshot, quantity, unit_price, price_at_order), '
            'order_status_events(status, note, created_at)',
          )
          .eq('id', id)
          .maybeSingle();
      if (row == null) return null;
      return _mapDbOrder(Map<String, dynamic>.from(row));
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

  static Future<bool> updateOrderStatus(
    String id,
    String status, {
    String? note,
  }) async {
    final c = client;
    final supaUser = c?.auth.currentUser;
    if (c == null || supaUser == null) return false;
    try {
      await c
          .from('orders')
          .update({'status': status, 'updated_at': DateTime.now().toIso8601String()})
          .eq('id', id);
      await c.from('order_status_events').insert({
        'order_id': id,
        'status': status,
        if (note != null && note.isNotEmpty) 'note': note,
        'created_by': supaUser.id,
      });
      return true;
    } catch (_) {
      return false;
    }
  }

  // -------------------- CUSTOM REQUESTS & QUOTES --------------------

  static Future<List<CustomRequestModel>?> fetchCustomRequests() async {
    final c = client;
    if (c == null || c.auth.currentUser == null) return null;
    try {
      final rows = await c
          .from('custom_requests')
          .select(
            'order_id, budget_min, budget_max, details, created_at, '
            'gift_tags(name), '
            'orders(id, user_id, status, created_at, custom_request, recipients(name, phone), order_quotes(amount, note, status, created_at))',
          )
          .order('created_at', ascending: false);

      return rows.map((raw) {
        final r = Map<String, dynamic>.from(raw);
        final order = r['orders'] is Map
            ? Map<String, dynamic>.from(r['orders'] as Map)
            : <String, dynamic>{};
        final tag = r['gift_tags'] is Map
            ? Map<String, dynamic>.from(r['gift_tags'] as Map)
            : null;
        final recList = order['recipients'] as List?;
        final rec = (recList != null && recList.isNotEmpty)
            ? Map<String, dynamic>.from(recList.first as Map)
            : null;
        final quoteList = order['order_quotes'] as List?;
        final quote = (quoteList != null && quoteList.isNotEmpty)
            ? Map<String, dynamic>.from(quoteList.first as Map)
            : null;

        final bMin = r['budget_min']?.toString();
        final bMax = r['budget_max']?.toString();
        final budget = (bMin != null && bMax != null)
            ? '₦$bMin - ₦$bMax'
            : (bMax != null ? '₦$bMax' : (bMin ?? 'Flexible'));

        return CustomRequestModel(
          id: r['order_id']?.toString() ?? '',
          userId: order['user_id']?.toString() ?? '',
          userName: rec?['name']?.toString() ?? 'Customer',
          purpose: tag?['name']?.toString() ?? 'Custom Request',
          budget: budget,
          description: r['details']?.toString() ??
              order['custom_request']?.toString() ??
              '',
          recipientDetails: rec != null
              ? '${rec['name'] ?? ''} (${rec['phone'] ?? ''})'
              : '',
          status: order['status']?.toString() ?? 'new',
          quoteAmount: double.tryParse(quote?['amount']?.toString() ?? ''),
          quoteMessage: quote?['note']?.toString(),
          createdAt:
              r['created_at']?.toString() ?? DateTime.now().toIso8601String(),
        );
      }).toList();
    } catch (_) {
      return null;
    }
  }

  static Future<CustomRequestModel?> fetchCustomRequestById(
      String orderId) async {
    final list = await fetchCustomRequests();
    return list?.where((r) => r.id == orderId).firstOrNull;
  }

  static Future<bool> sendOrderQuote({
    required String orderId,
    required double amount,
    required String message,
  }) async {
    final c = client;
    final supaUser = c?.auth.currentUser;
    if (c == null || supaUser == null) return false;
    try {
      await c.from('order_quotes').insert({
        'order_id': orderId,
        'amount': amount,
        'currency': 'NGN',
        'note': message,
        'status': 'sent',
        'created_by': supaUser.id,
      });
      await updateOrderStatus(orderId, 'quoted', note: message);
      return true;
    } catch (_) {
      return false;
    }
  }

  // -------------------- SUPPORT CONVERSATIONS --------------------

  static Future<List<ConversationModel>?> fetchConversations() async {
    final c = client;
    if (c == null || c.auth.currentUser == null) return null;
    try {
      final rows = await c
          .from('conversations')
          .select(
            'id, user_id, assigned_assistant_id, title, status, order_id, created_at, updated_at, '
            'messages(id, sender_id, sender_type, content, created_at)',
          )
          .order('updated_at', ascending: false);

      final profiles = await fetchProfiles() ?? const [];
      final nameMap = {for (final p in profiles) p.id: p.fullName};

      return rows.map((raw) {
        final r = Map<String, dynamic>.from(raw);
        final msgsRaw = (r['messages'] as List?) ?? const [];
        final msgs = msgsRaw.whereType<Map>().map((e) {
          final m = Map<String, dynamic>.from(e);
          final senderType = m['sender_type']?.toString() ?? 'user';
          return ChatMessageModel(
            id: m['id']?.toString() ?? '',
            senderId: m['sender_id']?.toString() ?? senderType,
            text: m['content']?.toString() ?? '',
            createdAt: m['created_at']?.toString() ??
                DateTime.now().toIso8601String(),
            isSystem: senderType == 'system',
          );
        }).toList()
          ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

        final uid = r['user_id']?.toString() ?? '';
        return ConversationModel(
          id: r['id']?.toString() ?? '',
          userId: uid,
          userName: nameMap[uid] ?? r['title']?.toString() ?? 'Customer',
          title: r['title']?.toString(),
          assignedTo: r['assigned_assistant_id']?.toString(),
          status: r['status']?.toString() ?? 'open_bot',
          messages: msgs,
          lastMessageAt: msgs.isNotEmpty
              ? msgs.last.createdAt
              : (r['updated_at']?.toString() ??
                  r['created_at']?.toString() ??
                  DateTime.now().toIso8601String()),
          createdAt: r['created_at']?.toString(),
          relatedOrderId: r['order_id']?.toString(),
        );
      }).toList();
    } catch (_) {
      return null;
    }
  }

  static Future<ConversationModel?> fetchConversationById(String id) async {
    final list = await fetchConversations();
    return list?.where((c) => c.id == id).firstOrNull;
  }

  static Future<bool> sendConversationMessage({
    required String conversationId,
    required String content,
    String senderType = 'admin',
  }) async {
    final c = client;
    final supaUser = c?.auth.currentUser;
    if (c == null || supaUser == null) return false;
    try {
      await c.from('messages').insert({
        'conversation_id': conversationId,
        'sender_id': supaUser.id,
        'sender_type': senderType,
        'content': content,
      });
      await c
          .from('conversations')
          .update({'updated_at': DateTime.now().toIso8601String()})
          .eq('id', conversationId);
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> assignConversation({
    required String conversationId,
    required String assistantId,
  }) async {
    final c = client;
    final supaUser = c?.auth.currentUser;
    if (c == null || supaUser == null) return false;
    try {
      await c.from('conversations').update({
        'assigned_assistant_id': assistantId,
        'status': 'assigned',
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', conversationId);
      await c.from('assistant_assignments').insert({
        'conversation_id': conversationId,
        'assistant_id': assistantId,
        'assigned_by': supaUser.id,
      });
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> resolveConversation(String conversationId) async {
    final c = client;
    if (c == null || c.auth.currentUser == null) return false;
    try {
      await c.from('conversations').update({
        'status': 'resolved',
        'is_closed': true,
        'closed_at': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', conversationId);
      return true;
    } catch (_) {
      return false;
    }
  }

  // -------------------- PROFILES / USERS --------------------

  static Future<AppUser?> fetchProfile(User authUser) async {
    final c = client;
    if (c == null) return null;
    try {
      final row = await c
          .from('profiles')
          .select(
              'id, email, full_name, phone, role, avatar_url, assistant_enabled, assistant_tasks, status, is_banned, created_at, updated_at')
          .eq('id', authUser.id)
          .maybeSingle();

      if (row == null) {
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
      return _mapDbProfile(Map<String, dynamic>.from(row), authUser: authUser);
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

  static Future<List<AppUser>?> fetchProfiles() async {
    final c = client;
    if (c == null || c.auth.currentUser == null) return null;
    try {
      final rows = await c
          .from('profiles')
          .select(
              'id, email, full_name, phone, role, avatar_url, assistant_enabled, assistant_tasks, status, is_banned, created_at, updated_at')
          .order('created_at', ascending: false);
      return rows
          .map((r) => _mapDbProfile(Map<String, dynamic>.from(r)))
          .toList();
    } catch (_) {
      return null;
    }
  }

  static Future<AppUser?> fetchProfileById(String id) async {
    final c = client;
    if (c == null || c.auth.currentUser == null) return null;
    try {
      final row = await c
          .from('profiles')
          .select(
              'id, email, full_name, phone, role, avatar_url, assistant_enabled, assistant_tasks, status, is_banned, created_at, updated_at')
          .eq('id', id)
          .maybeSingle();
      if (row == null) return null;
      return _mapDbProfile(Map<String, dynamic>.from(row));
    } catch (_) {
      return null;
    }
  }

  static Future<bool> updateOwnProfile({
    String? fullName,
    String? avatarUrl,
    String? status,
  }) async {
    final c = client;
    final supaUser = c?.auth.currentUser;
    if (c == null || supaUser == null) return false;
    try {
      await c.from('profiles').update({
        'updated_at': DateTime.now().toIso8601String(),
        'full_name': ?fullName,
        'avatar_url': ?avatarUrl,
        'status': ?status,
      }).eq('id', supaUser.id);
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<String?> createCustomRequest({
    required String purpose,
    required double budgetMin,
    required double budgetMax,
    required String details,
  }) async {
    final c = client;
    final supaUser = c?.auth.currentUser;
    if (c == null || supaUser == null) return null;
    try {
      final orderRow = await c
          .from('orders')
          .insert({
            'user_id': supaUser.id,
            'total_amount': budgetMax,
            'status': 'new',
            'payment_status': 'unpaid',
            'order_kind': 'custom_request',
            'custom_request': details,
          })
          .select('id')
          .single();
      final orderId = orderRow['id'].toString();

      await c.from('custom_requests').insert({
        'order_id': orderId,
        'budget_min': budgetMin,
        'budget_max': budgetMax,
        'details': 'Purpose: $purpose\n$details',
      });

      final conv = await c
          .from('conversations')
          .insert({
            'user_id': supaUser.id,
            'type': 'support',
            'order_id': orderId,
            'title': 'Custom Request - $purpose',
          })
          .select('id')
          .single();
      final convId = conv['id'].toString();

      await c.from('messages').insert({
        'conversation_id': convId,
        'sender_id': supaUser.id,
        'sender_type': 'user',
        'content':
            'New Custom Request:\nPurpose: $purpose\nBudget: ₦${budgetMin.toStringAsFixed(0)} - ₦${budgetMax.toStringAsFixed(0)}\nDetails: $details',
      });
      await c.from('messages').insert({
        'conversation_id': convId,
        'sender_id': null,
        'sender_type': 'bot',
        'content':
            "We've received your custom request! An agent will review it and get back to you shortly.",
      });
      return convId;
    } catch (_) {
      return null;
    }
  }

  static Future<AppUser?> updateProfileAdmin({
    required String id,
    UserRole? role,
    bool? assistantEnabled,
    List<String>? assistantTasks,
    bool? isBanned,
  }) async {
    final c = client;
    if (c == null || c.auth.currentUser == null) return null;
    final payload = <String, dynamic>{
      'updated_at': DateTime.now().toIso8601String(),
      if (role != null) 'role': role.value,
      'assistant_enabled': ?assistantEnabled,
      'assistant_tasks': ?assistantTasks,
      'is_banned': ?isBanned,
    };
    final row = await c
        .from('profiles')
        .update(payload)
        .eq('id', id)
        .select(
            'id, email, full_name, phone, role, avatar_url, assistant_enabled, assistant_tasks, status, is_banned, created_at, updated_at')
        .single();
    return _mapDbProfile(Map<String, dynamic>.from(row));
  }

  // -------------------- ADMIN DASHBOARD KPIs --------------------

  static Future<
      ({
        DashboardKPIs kpis,
        List<ActivityEventModel> activity,
        List<AppUser> onlineAssistants,
      })?> fetchAdminDashboardData() async {
    final c = client;
    if (c == null || c.auth.currentUser == null) return null;
    try {
      final results = await Future.wait<dynamic>([
        c.from('orders').select('id, total_amount, status, payment_status, created_at'),
        c.from('conversations').select('id, status'),
        c.from('banners').select('id'),
        c.from('custom_requests').select('order_id'),
        fetchProfiles(),
        c
            .from('order_status_events')
            .select('id, order_id, status, note, created_at')
            .order('created_at', ascending: false)
            .limit(10),
      ]);

      final orders = (results[0] as List).cast<Map<String, dynamic>>();
      final convs = (results[1] as List).cast<Map<String, dynamic>>();
      final banners = (results[2] as List).cast<Map<String, dynamic>>();
      final reqs = (results[3] as List).cast<Map<String, dynamic>>();
      final profiles = (results[4] as List<AppUser>?) ?? const <AppUser>[];
      final events = (results[5] as List).cast<Map<String, dynamic>>();

      double revenue = 0;
      for (final o in orders) {
        if (o['status'] != 'cancelled') {
          revenue += double.tryParse(o['total_amount']?.toString() ?? '') ?? 0;
        }
      }

      final pendingSupport = convs
          .where((cv) => cv['status'] != 'resolved')
          .length;
      final assistants =
          profiles.where((p) => p.role == UserRole.assistant).toList();
      final onlineAssistants =
          assistants.where((a) => a.assistantStatus == 'online').toList();

      final activity = events.map((e) {
        final oid = e['order_id']?.toString() ?? '';
        final shortId = oid.length > 8 ? oid.substring(0, 8) : oid;
        final status = e['status']?.toString() ?? '';
        final note = e['note']?.toString();
        return ActivityEventModel(
          id: e['id']?.toString() ?? '',
          type: 'order_status',
          description: note != null && note.isNotEmpty
              ? 'Order #$shortId → $status ($note)'
              : 'Order #$shortId → $status',
          createdAt:
              e['created_at']?.toString() ?? DateTime.now().toIso8601String(),
        );
      }).toList();

      if (activity.isEmpty && orders.isNotEmpty) {
        final sorted = List<Map<String, dynamic>>.from(orders)
          ..sort((a, b) => (b['created_at']?.toString() ?? '')
              .compareTo(a['created_at']?.toString() ?? ''));
        for (final o in sorted.take(10)) {
          final oid = o['id']?.toString() ?? '';
          final shortId = oid.length > 8 ? oid.substring(0, 8) : oid;
          activity.add(ActivityEventModel(
            id: oid,
            type: 'order',
            description: 'Order #$shortId (${o['status']})',
            createdAt:
                o['created_at']?.toString() ?? DateTime.now().toIso8601String(),
          ));
        }
      }

      return (
        kpis: DashboardKPIs(
          totalOrders: orders.length,
          pendingEscalations: pendingSupport,
          revenue: revenue,
          activeUsers: profiles.length,
          pendingRequests: reqs.length,
          totalBanners: banners.length,
          onlineAssistants: onlineAssistants.length,
          totalAssistants: assistants.length,
        ),
        activity: activity,
        onlineAssistants: onlineAssistants,
      );
    } catch (_) {
      return null;
    }
  }
}
