import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:gifts_and_more/data/mock_seed_data.dart';
import 'package:gifts_and_more/models/models.dart';
import 'package:gifts_and_more/services/supabase_service.dart';

class _StorageKeys {
  static const String users = 'mock_users';
  static const String passwords = 'mock_passwords';
  static const String products = 'mock_products';
  static const String banners = 'mock_banners';
  static const String orders = 'mock_orders';
  static const String requests = 'mock_requests';
  static const String conversations = 'mock_conversations';
  static const String activity = 'mock_activity';
}

class MockStore {
  MockStore._();
  static final MockStore instance = MockStore._();

  List<AppUser> users = buildSeedUsers();
  Map<String, String> passwords = Map<String, String>.from(defaultSeedPasswords);
  List<StoreProduct> products = List<StoreProduct>.from(seedProducts);
  List<BannerModel> banners = List<BannerModel>.from(seedBanners);
  List<OrderModel> orders = buildSeedOrders();
  List<CustomRequestModel> requests = buildSeedRequests();
  List<ConversationModel> conversations =
      List<ConversationModel>.from(seedConversations);
  List<ActivityEventModel> activity =
      List<ActivityEventModel>.from(seedActivity);

  bool _initialized = false;
  Future<void>? _initFuture;

  Future<void> ensureInitialized() {
    if (_initialized) return Future.value();
    _initFuture ??= _loadFromStorage();
    return _initFuture!;
  }

  Future<void> _loadFromStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final seedUsersList = buildSeedUsers();

      final uRaw = prefs.getString(_StorageKeys.users);
      if (uRaw != null) {
        final decoded = (jsonDecode(uRaw) as List)
            .whereType<Map>()
            .map((e) => AppUser.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        users = decoded;

        // Force-sync critical admin/assistant accounts so defaults never break.
        const criticalIds = ['u1', 'u2', 'u3', 'u_test_va'];
        for (final id in criticalIds) {
          final seed = seedUsersList.where((u) => u.id == id).firstOrNull;
          if (seed != null) {
            final idx = users.indexWhere((u) => u.id == id);
            if (idx != -1) {
              users[idx] = seed.copyWith(
                assistantStatus: users[idx].assistantStatus,
                activityLog: users[idx].activityLog.isNotEmpty
                    ? users[idx].activityLog
                    : seed.activityLog,
              );
            } else {
              users.add(seed);
            }
          }
        }

        users = users.where((u) {
          final critical = seedUsersList
              .where((cu) => cu.email.toLowerCase() == u.email.toLowerCase())
              .firstOrNull;
          if (critical != null && critical.id != u.id) return false;
          return true;
        }).toList();

        await _save(_StorageKeys.users, users.map((e) => e.toJson()).toList());
      }

      final pwdRaw = prefs.getString(_StorageKeys.passwords);
      if (pwdRaw != null) {
        final decoded = Map<String, dynamic>.from(jsonDecode(pwdRaw) as Map);
        passwords = decoded.map((k, v) => MapEntry(k, v.toString()));
        passwords.addAll(defaultSeedPasswords);
        await _save(_StorageKeys.passwords, passwords);
      }

      final pRaw = prefs.getString(_StorageKeys.products);
      if (pRaw != null) {
        products = (jsonDecode(pRaw) as List)
            .whereType<Map>()
            .map((e) => StoreProduct.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        final p7Seed = seedProducts.where((p) => p.id == 'p7').firstOrNull;
        final p7Idx = products.indexWhere((p) => p.id == 'p7');
        if (p7Seed != null && p7Idx != -1) {
          products[p7Idx] = p7Seed;
        }
      }

      final bRaw = prefs.getString(_StorageKeys.banners);
      if (bRaw != null) {
        banners = (jsonDecode(bRaw) as List)
            .whereType<Map>()
            .map((e) => BannerModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }

      final oRaw = prefs.getString(_StorageKeys.orders);
      if (oRaw != null) {
        orders = (jsonDecode(oRaw) as List)
            .whereType<Map>()
            .map((e) => OrderModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        final seedOrd =
            buildSeedOrders().where((o) => o.id == 'ord-1004').firstOrNull;
        if (seedOrd != null && !orders.any((o) => o.id == 'ord-1004')) {
          orders.insert(0, seedOrd);
        }
      }

      final rRaw = prefs.getString(_StorageKeys.requests);
      if (rRaw != null) {
        requests = (jsonDecode(rRaw) as List)
            .whereType<Map>()
            .map((e) => CustomRequestModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        final seedReq =
            buildSeedRequests().where((r) => r.id == 'req-3').firstOrNull;
        if (seedReq != null && !requests.any((r) => r.id == 'req-3')) {
          requests.insert(0, seedReq);
        }
      }

      final cRaw = prefs.getString(_StorageKeys.conversations);
      if (cRaw != null) {
        conversations = (jsonDecode(cRaw) as List)
            .whereType<Map>()
            .map((e) => ConversationModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }

      final aRaw = prefs.getString(_StorageKeys.activity);
      if (aRaw != null) {
        activity = (jsonDecode(aRaw) as List)
            .whereType<Map>()
            .map((e) => ActivityEventModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    } catch (_) {
      // Keep default seed data if persisted payload is unreadable.
    } finally {
      _initialized = true;
    }
  }

  Future<void> _save(String key, Object value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, jsonEncode(value));
  }

  // --- AUTH ---
  Future<AppUser?> verifyCredentials(String email, String password) async {
    await ensureInitialized();
    final lower = email.trim().toLowerCase();
    final user = users.where((u) => u.email.toLowerCase() == lower).firstOrNull;
    if (user == null) return null;

    final storedPass = passwords[user.id];
    if (storedPass == password) return user;
    if (storedPass == null && password == 'password') return user;
    return null;
  }

  // --- USERS ---
  Future<List<AppUser>> getUsers() async {
    await ensureInitialized();
    return List<AppUser>.from(users);
  }

  Future<AppUser?> getUser(String id) async {
    await ensureInitialized();
    return users.where((u) => u.id == id).firstOrNull;
  }

  Future<AppUser?> updateUser(String id, AppUser Function(AppUser) updater) async {
    await ensureInitialized();
    final idx = users.indexWhere((u) => u.id == id);
    if (idx == -1) return null;
    users[idx] = updater(users[idx]);
    await _save(_StorageKeys.users, users.map((e) => e.toJson()).toList());
    return users[idx];
  }

  Future<void> deleteUser(String id) async {
    await ensureInitialized();
    final user = users.where((u) => u.id == id).firstOrNull;
    users.removeWhere((u) => u.id == id);
    passwords.remove(id);
    await _save(_StorageKeys.users, users.map((e) => e.toJson()).toList());
    await _save(_StorageKeys.passwords, passwords);
    if (user?.role == UserRole.assistant) {
      await _logActivity('assistant_deleted', 'Assistant ${user!.fullName} deleted');
    }
  }

  Future<AppUser> createAssistant({
    required String email,
    required String fullName,
    required List<String> tasks,
    required String password,
  }) async {
    await ensureInitialized();
    final newUser = AppUser(
      id: 'asst-${DateTime.now().millisecondsSinceEpoch}',
      email: email.trim(),
      fullName: fullName.trim(),
      role: UserRole.assistant,
      isBanned: false,
      createdAt: DateTime.now().toIso8601String(),
      avatar:
          'https://ui-avatars.com/api/?name=${Uri.encodeComponent(fullName.trim())}&background=8B5CF6&color=fff',
      assistantTasks: List<String>.from(tasks),
      assistantStatus: 'offline',
      assistantEnabled: true,
    );
    users.insert(0, newUser);
    passwords[newUser.id] = password;
    await _save(_StorageKeys.users, users.map((e) => e.toJson()).toList());
    await _save(_StorageKeys.passwords, passwords);
    await _logActivity('assistant_created', 'Assistant ${newUser.fullName} created');
    return newUser;
  }

  Future<void> toggleAssistantStatus(String id, bool enabled) async {
    final user = await updateUser(id, (u) => u.copyWith(assistantEnabled: enabled));
    if (user != null) {
      await _logActivity(
        'assistant_updated',
        'Assistant ${user.fullName} ${enabled ? 'enabled' : 'disabled'}',
      );
    }
  }

  Future<void> setAvailability(String id, String status) async {
    await updateUser(
      id,
      (u) => u.copyWith(
        assistantStatus: status,
        lastActive: DateTime.now().toIso8601String(),
      ),
    );
  }

  Future<List<AppUser>> getAssistants() async {
    await ensureInitialized();
    return users.where((u) => u.role == UserRole.assistant).toList();
  }

  Future<String> resetPassword(String id) async {
    await ensureInitialized();
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    final rng = Random.secure();
    final generated =
        List.generate(8, (_) => chars[rng.nextInt(chars.length)]).join();
    passwords[id] = generated;
    await _save(_StorageKeys.passwords, passwords);
    await _logActivity('password_reset', 'Password reset for user $id');
    return generated;
  }

  Future<AppUser> createUser({
    required String email,
    required String password,
    required String fullName,
    required String username,
  }) async {
    await ensureInitialized();
    final normalizedEmail = email.trim().toLowerCase();
    if (users.any((u) => u.email.toLowerCase() == normalizedEmail)) {
      throw Exception('User already exists');
    }

    final newUser = AppUser(
      id: 'u-${DateTime.now().millisecondsSinceEpoch}',
      email: email.trim(),
      fullName: fullName.trim(),
      username: username.trim(),
      role: UserRole.user,
      createdAt: DateTime.now().toIso8601String(),
      avatar:
          'https://ui-avatars.com/api/?name=${Uri.encodeComponent(fullName.trim())}&background=random',
      isBanned: false,
    );
    users.add(newUser);
    passwords[newUser.id] = password;
    await _save(_StorageKeys.users, users.map((e) => e.toJson()).toList());
    await _save(_StorageKeys.passwords, passwords);
    await _logActivity('user_signup', 'User ${newUser.fullName} signed up');
    return newUser;
  }

  // --- PRODUCTS ---
  Future<List<StoreProduct>> getProducts() async {
    await ensureInitialized();
    final remote = await SupabaseService.fetchProducts();
    if (remote != null && remote.isNotEmpty) {
      products = remote;
      return List<StoreProduct>.from(remote);
    }
    return List<StoreProduct>.from(products);
  }

  Future<StoreProduct?> getProduct(String id) async {
    await ensureInitialized();
    final remote = await SupabaseService.fetchProductById(id);
    if (remote != null) return remote;
    return products.where((p) => p.id == id).firstOrNull;
  }

  Future<StoreProduct> createProduct(StoreProduct product) async {
    await ensureInitialized();
    final remote = await SupabaseService.createProduct(product);
    if (remote != null) {
      products.insert(0, remote);
      await _save(_StorageKeys.products, products.map((e) => e.toJson()).toList());
      await _logActivity('product_created', 'Product ${remote.name} created');
      return remote;
    }
    final created = StoreProduct(
      id: 'p${DateTime.now().millisecondsSinceEpoch}',
      name: product.name,
      description: product.description,
      price: product.price,
      salesPrice: product.salesPrice,
      salesStartDate: product.salesStartDate,
      salesEndDate: product.salesEndDate,
      isActive: product.isActive,
      categories: product.categories,
      gender: product.gender,
      stock: product.stock,
      images: product.images,
      tags: product.tags,
      colors: product.colors,
      sizes: product.sizes,
    );
    products.add(created);
    await _save(_StorageKeys.products, products.map((e) => e.toJson()).toList());
    await _logActivity('product_created', 'Product ${created.name} created');
    return created;
  }

  Future<StoreProduct?> updateProduct(
    String id,
    StoreProduct Function(StoreProduct) updater,
  ) async {
    await ensureInitialized();
    final idx = products.indexWhere((p) => p.id == id);
    final base = idx != -1
        ? products[idx]
        : await SupabaseService.fetchProductById(id);
    if (base == null) return null;
    final next = updater(base);
    final remote = await SupabaseService.updateProduct(next);
    final saved = remote ?? next;
    if (idx != -1) {
      products[idx] = saved;
    } else {
      products.insert(0, saved);
    }
    await _save(_StorageKeys.products, products.map((e) => e.toJson()).toList());
    await _logActivity('product_updated', 'Product ${saved.name} updated');
    return saved;
  }

  Future<void> deleteProduct(String id) async {
    await ensureInitialized();
    await SupabaseService.deleteProduct(id);
    products.removeWhere((p) => p.id == id);
    await _save(_StorageKeys.products, products.map((e) => e.toJson()).toList());
  }

  // --- ORDERS ---
  Future<List<OrderModel>> getOrders() async {
    await ensureInitialized();
    final remote = await SupabaseService.fetchOrders();
    if (remote != null && remote.isNotEmpty) {
      orders = remote;
      return List<OrderModel>.from(remote);
    }
    return List<OrderModel>.from(orders);
  }

  Future<OrderModel?> getOrder(String id) async {
    await ensureInitialized();
    final remote = await SupabaseService.fetchOrders();
    if (remote != null) {
      final hit = remote.where((o) => o.id == id).firstOrNull;
      if (hit != null) return hit;
    }
    return orders.where((o) => o.id == id).firstOrNull;
  }

  Future<OrderModel> createOrder(OrderModel order) async {
    await ensureInitialized();
    orders.insert(0, order);
    await _save(_StorageKeys.orders, orders.map((e) => e.toJson()).toList());
    await _logActivity(
      'order_placed',
      'Order #${order.id} placed by ${order.userName}',
    );
    return order;
  }

  Future<OrderModel?> updateOrderStatus(
    String id,
    String status, {
    String? note,
  }) async {
    await ensureInitialized();
    await SupabaseService.updateOrderStatus(id, status);
    final idx = orders.indexWhere((o) => o.id == id);
    if (idx == -1) return null;
    final current = orders[idx];
    final timeline = List<OrderTimelineEvent>.from(current.timeline)
      ..add(OrderTimelineEvent(
        status: status,
        date: DateTime.now().toIso8601String(),
        note: note,
      ));
    orders[idx] = current.copyWith(status: status, timeline: timeline);
    await _save(_StorageKeys.orders, orders.map((e) => e.toJson()).toList());
    await _logActivity('order_updated', 'Order $id updated to $status');
    return orders[idx];
  }

  // --- REQUESTS ---
  Future<List<CustomRequestModel>> getRequests() async {
    await ensureInitialized();
    return List<CustomRequestModel>.from(requests);
  }

  Future<CustomRequestModel> createRequest(CustomRequestModel request) async {
    await ensureInitialized();
    requests.insert(0, request);
    await _save(_StorageKeys.requests, requests.map((e) => e.toJson()).toList());
    await _logActivity(
      'request_submitted',
      'New Custom Request from ${request.userName}',
    );
    return request;
  }

  Future<CustomRequestModel?> updateRequestStatus(
    String id,
    String status, {
    double? quoteAmount,
    String? quoteMessage,
  }) async {
    await ensureInitialized();
    final idx = requests.indexWhere((r) => r.id == id);
    if (idx == -1) return null;
    requests[idx] = requests[idx].copyWith(
      status: status,
      quoteAmount: quoteAmount,
      quoteMessage: quoteMessage,
    );
    await _save(_StorageKeys.requests, requests.map((e) => e.toJson()).toList());
    return requests[idx];
  }

  // --- BANNERS ---
  Future<List<BannerModel>> getBanners() async {
    await ensureInitialized();
    return List<BannerModel>.from(banners);
  }

  Future<BannerModel?> getBanner(String id) async {
    await ensureInitialized();
    return banners.where((b) => b.id == id).firstOrNull;
  }

  Future<BannerModel> createBanner(BannerModel banner) async {
    await ensureInitialized();
    final created = BannerModel(
      id: 'b${DateTime.now().millisecondsSinceEpoch}',
      title: banner.title,
      subtitle: banner.subtitle,
      image: banner.image,
      ctaLink: banner.ctaLink,
      linkTarget: banner.linkTarget,
      isActive: banner.isActive,
      sortOrder: banner.sortOrder,
    );
    banners.add(created);
    await _save(_StorageKeys.banners, banners.map((e) => e.toJson()).toList());
    await _logActivity('banner_updated', 'Banner ${created.title} created');
    return created;
  }

  Future<BannerModel?> updateBanner(
    String id,
    BannerModel Function(BannerModel) updater,
  ) async {
    await ensureInitialized();
    final idx = banners.indexWhere((b) => b.id == id);
    if (idx == -1) return null;
    banners[idx] = updater(banners[idx]);
    await _save(_StorageKeys.banners, banners.map((e) => e.toJson()).toList());
    await _logActivity('banner_updated', 'Banner $id updated');
    return banners[idx];
  }

  Future<void> deleteBanner(String id) async {
    await ensureInitialized();
    banners.removeWhere((b) => b.id == id);
    await _save(_StorageKeys.banners, banners.map((e) => e.toJson()).toList());
    await _logActivity('banner_updated', 'Banner $id deleted');
  }

  // --- CONVERSATIONS ---
  Future<List<ConversationModel>> getConversations() async {
    await ensureInitialized();
    return List<ConversationModel>.from(conversations);
  }

  Future<ConversationModel?> getConversation(String id) async {
    await ensureInitialized();
    return conversations.where((c) => c.id == id).firstOrNull;
  }

  Future<ConversationModel> createConversation({
    required String userId,
    required String userName,
    String title = 'Support Chat',
    String status = 'unassigned',
    String? relatedOrderId,
  }) async {
    await ensureInitialized();
    final now = DateTime.now().toIso8601String();
    final conv = ConversationModel(
      id: 'conv-${DateTime.now().millisecondsSinceEpoch}',
      userId: userId,
      userName: userName,
      title: title,
      status: status,
      messages: const [],
      lastMessageAt: now,
      createdAt: now,
      relatedOrderId: relatedOrderId,
    );
    conversations.insert(0, conv);
    await _save(
      _StorageKeys.conversations,
      conversations.map((e) => e.toJson()).toList(),
    );
    return conv;
  }

  Future<ConversationModel?> updateConversation(
    String id,
    ConversationModel Function(ConversationModel) updater,
  ) async {
    await ensureInitialized();
    final idx = conversations.indexWhere((c) => c.id == id);
    if (idx == -1) return null;
    conversations[idx] = updater(conversations[idx]);
    await _save(
      _StorageKeys.conversations,
      conversations.map((e) => e.toJson()).toList(),
    );
    return conversations[idx];
  }

  Future<ChatMessageModel?> addMessage(
    String conversationId,
    String text,
    String senderId, {
    List<MessageAttachmentModel> attachments = const [],
  }) async {
    await ensureInitialized();
    final idx = conversations.indexWhere((c) => c.id == conversationId);
    if (idx == -1) return null;
    final now = DateTime.now().toIso8601String();
    final msg = ChatMessageModel(
      id: 'msg-${DateTime.now().millisecondsSinceEpoch}',
      senderId: senderId,
      text: text,
      createdAt: now,
      attachments: attachments,
    );
    final updatedMessages = List<ChatMessageModel>.from(conversations[idx].messages)
      ..add(msg);
    conversations[idx] = conversations[idx].copyWith(
      messages: updatedMessages,
      lastMessageAt: now,
    );
    await _save(
      _StorageKeys.conversations,
      conversations.map((e) => e.toJson()).toList(),
    );
    return msg;
  }

  // --- ACTIVITY ---
  Future<List<ActivityEventModel>> getActivity() async {
    await ensureInitialized();
    final copy = List<ActivityEventModel>.from(activity);
    copy.sort((a, b) {
      final ad = DateTime.tryParse(a.createdAt) ?? DateTime(1970);
      final bd = DateTime.tryParse(b.createdAt) ?? DateTime(1970);
      return bd.compareTo(ad);
    });
    return copy;
  }

  Future<void> _logActivity(String type, String description) async {
    activity.insert(
      0,
      ActivityEventModel(
        id: 'evt-${DateTime.now().millisecondsSinceEpoch}',
        type: type,
        description: description,
        createdAt: DateTime.now().toIso8601String(),
        performerName: 'Admin',
      ),
    );
    await _save(_StorageKeys.activity, activity.map((e) => e.toJson()).toList());
  }

  // --- KPIS ---
  Future<DashboardKPIs> getKPIs() async {
    await ensureInitialized();
    final assistants = users.where((u) => u.role == UserRole.assistant).toList();
    return DashboardKPIs(
      totalOrders: orders.length,
      pendingEscalations:
          conversations.where((c) => c.status == 'unassigned').length,
      revenue: orders.fold(0.0, (sum, o) => sum + o.totalAmount),
      activeUsers: users.length,
      pendingRequests: requests
          .where((r) => r.status == 'new' || r.status == 'in_review')
          .length,
      totalBanners: banners.length,
      onlineAssistants:
          assistants.where((a) => a.assistantStatus == 'online').length,
      totalAssistants: assistants.length,
    );
  }
}
