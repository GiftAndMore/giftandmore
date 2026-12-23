enum UserRole {
  user,
  assistant,
  admin;

  String get value => name;

  static UserRole fromString(String? raw) {
    switch (raw) {
      case 'admin':
        return UserRole.admin;
      case 'assistant':
        return UserRole.assistant;
      default:
        return UserRole.user;
    }
  }
}

class AssistantTasks {
  static const String liveAgentSupport = 'live_agent_support';
  static const String manageProducts = 'manage_products';
  static const String addProducts = 'add_products';
  static const String updateOrders = 'update_orders';
  static const String manageBanners = 'manage_banners';
  static const String manageCustomRequests = 'manage_custom_requests';

  static const List<String> all = [
    liveAgentSupport,
    manageProducts,
    addProducts,
    updateOrders,
    manageBanners,
    manageCustomRequests,
  ];

  static const Map<String, String> labels = {
    liveAgentSupport: 'Live Agent Support',
    manageProducts: 'Manage Products (Edit/Delete)',
    addProducts: 'Add Products',
    updateOrders: 'Update Orders',
    manageBanners: 'Manage Banners',
    manageCustomRequests: 'Manage Custom Requests',
  };

  static String format(String task) {
    return task
        .replaceAll('_', ' ')
        .split(' ')
        .where((w) => w.isNotEmpty)
        .map((w) => w[0].toUpperCase() + w.substring(1))
        .join(' ');
  }
}

class AssistantActivityLog {
  final String id;
  final String action;
  final String details;
  final String timestamp;

  const AssistantActivityLog({
    required this.id,
    required this.action,
    required this.details,
    required this.timestamp,
  });

  factory AssistantActivityLog.fromJson(Map<String, dynamic> json) {
    return AssistantActivityLog(
      id: json['id']?.toString() ?? '',
      action: json['action']?.toString() ?? '',
      details: json['details']?.toString() ?? '',
      timestamp: json['timestamp']?.toString() ?? DateTime.now().toIso8601String(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'action': action,
        'details': details,
        'timestamp': timestamp,
      };
}

class AppUser {
  final String id;
  final String email;
  final String fullName;
  final String? username;
  final UserRole role;
  final String? avatar;
  final bool isBanned;
  final String createdAt;
  final List<String> assistantTasks;
  final String assistantStatus;
  final String? lastActive;
  final List<AssistantActivityLog> activityLog;
  final bool assistantEnabled;

  const AppUser({
    required this.id,
    required this.email,
    required this.fullName,
    this.username,
    required this.role,
    this.avatar,
    this.isBanned = false,
    required this.createdAt,
    this.assistantTasks = const [],
    this.assistantStatus = 'offline',
    this.lastActive,
    this.activityLog = const [],
    this.assistantEnabled = true,
  });

  AppUser copyWith({
    String? email,
    String? fullName,
    String? username,
    UserRole? role,
    String? avatar,
    bool? isBanned,
    List<String>? assistantTasks,
    String? assistantStatus,
    String? lastActive,
    List<AssistantActivityLog>? activityLog,
    bool? assistantEnabled,
  }) {
    return AppUser(
      id: id,
      email: email ?? this.email,
      fullName: fullName ?? this.fullName,
      username: username ?? this.username,
      role: role ?? this.role,
      avatar: avatar ?? this.avatar,
      isBanned: isBanned ?? this.isBanned,
      createdAt: createdAt,
      assistantTasks: assistantTasks ?? this.assistantTasks,
      assistantStatus: assistantStatus ?? this.assistantStatus,
      lastActive: lastActive ?? this.lastActive,
      activityLog: activityLog ?? this.activityLog,
      assistantEnabled: assistantEnabled ?? this.assistantEnabled,
    );
  }

  bool hasTask(String task) {
    if (role == UserRole.admin) return true;
    return assistantTasks.contains(task);
  }

  factory AppUser.fromJson(Map<String, dynamic> json) {
    final metadata = json['user_metadata'] is Map
        ? Map<String, dynamic>.from(json['user_metadata'] as Map)
        : null;
    final tasksRaw = json['assistant_tasks'];
    final logRaw = json['activity_log'];
    return AppUser(
      id: json['id']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      fullName: json['full_name']?.toString() ??
          metadata?['full_name']?.toString() ??
          '',
      username: json['username']?.toString() ?? metadata?['username']?.toString(),
      role: UserRole.fromString(json['role']?.toString()),
      avatar: json['avatar']?.toString(),
      isBanned: json['is_banned'] == true,
      createdAt:
          json['created_at']?.toString() ?? DateTime.now().toIso8601String(),
      assistantTasks: tasksRaw is List
          ? tasksRaw.map((e) => e.toString()).toList()
          : const [],
      assistantStatus: json['assistant_status']?.toString() ?? 'offline',
      lastActive: json['last_active']?.toString(),
      activityLog: logRaw is List
          ? logRaw
              .whereType<Map>()
              .map((e) =>
                  AssistantActivityLog.fromJson(Map<String, dynamic>.from(e)))
              .toList()
          : const [],
      assistantEnabled: json['assistant_enabled'] != false,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'full_name': fullName,
        'role': role.value,
        'avatar': avatar,
        'is_banned': isBanned,
        'created_at': createdAt,
        'assistant_tasks': assistantTasks,
        'assistant_status': assistantStatus,
        'last_active': lastActive,
        'activity_log': activityLog.map((e) => e.toJson()).toList(),
        'assistant_enabled': assistantEnabled,
        'user_metadata': {
          'full_name': fullName,
          if (username != null) 'username': username,
        },
      };
}

class StoreProduct {
  final String id;
  final String name;
  final String description;
  final double price;
  final double? salesPrice;
  final String? salesStartDate;
  final String? salesEndDate;
  final bool isActive;
  final List<String> categories;
  final String gender;
  final int stock;
  final List<String> images;
  final List<String> tags;
  final List<String> colors;
  final List<String> sizes;
  final double? rating;
  final int? reviewsCount;

  const StoreProduct({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    this.salesPrice,
    this.salesStartDate,
    this.salesEndDate,
    this.isActive = true,
    required this.categories,
    this.gender = 'Unisex',
    this.stock = 0,
    this.images = const [],
    this.tags = const [],
    this.colors = const [],
    this.sizes = const [],
    this.rating,
    this.reviewsCount,
  });

  bool get isOnSale {
    final sp = salesPrice;
    if (sp == null || sp <= 0 || sp >= price) return false;
    final now = DateTime.now();
    if (salesStartDate != null && salesStartDate!.isNotEmpty) {
      final start = DateTime.tryParse(salesStartDate!);
      if (start != null && start.isAfter(now)) return false;
    }
    if (salesEndDate != null && salesEndDate!.isNotEmpty) {
      final end = DateTime.tryParse(salesEndDate!);
      if (end != null && end.isBefore(now)) return false;
    }
    return true;
  }

  int get discountPercent {
    if (!isOnSale || salesPrice == null || price <= 0) return 0;
    return (((price - salesPrice!) / price) * 100).round();
  }

  StoreProduct copyWith({
    String? name,
    String? description,
    double? price,
    double? salesPrice,
    bool clearSalesPrice = false,
    String? salesStartDate,
    String? salesEndDate,
    bool? isActive,
    List<String>? categories,
    String? gender,
    int? stock,
    List<String>? images,
    List<String>? tags,
    List<String>? colors,
    List<String>? sizes,
  }) {
    return StoreProduct(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      price: price ?? this.price,
      salesPrice: clearSalesPrice ? null : (salesPrice ?? this.salesPrice),
      salesStartDate: salesStartDate ?? this.salesStartDate,
      salesEndDate: salesEndDate ?? this.salesEndDate,
      isActive: isActive ?? this.isActive,
      categories: categories ?? this.categories,
      gender: gender ?? this.gender,
      stock: stock ?? this.stock,
      images: images ?? this.images,
      tags: tags ?? this.tags,
      colors: colors ?? this.colors,
      sizes: sizes ?? this.sizes,
      rating: rating,
      reviewsCount: reviewsCount,
    );
  }

  factory StoreProduct.fromJson(Map<String, dynamic> json) {
    final catRaw = json['category'];
    List<String> cats;
    if (catRaw is List) {
      cats = catRaw.map((e) => e.toString()).toList();
    } else if (catRaw != null && catRaw.toString().isNotEmpty) {
      cats = [catRaw.toString()];
    } else {
      cats = ['General'];
    }

    return StoreProduct(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      price: (json['price'] as num?)?.toDouble() ?? 0,
      salesPrice: (json['sales_price'] as num?)?.toDouble(),
      salesStartDate: json['sales_start_date']?.toString(),
      salesEndDate: json['sales_end_date']?.toString(),
      isActive: json['is_active'] != false,
      categories: cats,
      gender: json['gender']?.toString() ?? 'Unisex',
      stock: (json['stock'] as num?)?.toInt() ?? 0,
      images: (json['images'] as List?)?.map((e) => e.toString()).toList() ??
          const [],
      tags:
          (json['tags'] as List?)?.map((e) => e.toString()).toList() ?? const [],
      colors: (json['colors'] as List?)?.map((e) => e.toString()).toList() ??
          const [],
      sizes:
          (json['sizes'] as List?)?.map((e) => e.toString()).toList() ?? const [],
      rating: (json['rating'] as num?)?.toDouble(),
      reviewsCount: (json['reviews_count'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'price': price,
        if (salesPrice != null) 'sales_price': salesPrice,
        if (salesStartDate != null) 'sales_start_date': salesStartDate,
        if (salesEndDate != null) 'sales_end_date': salesEndDate,
        'is_active': isActive,
        'category': categories,
        'gender': gender,
        'stock': stock,
        'images': images,
        'tags': tags,
        'colors': colors,
        'sizes': sizes,
        if (rating != null) 'rating': rating,
        if (reviewsCount != null) 'reviews_count': reviewsCount,
      };
}

class CatalogMedia {
  final String type; // 'image' | 'video'
  final String url;

  const CatalogMedia({required this.type, required this.url});
}

class CatalogProduct {
  final String id;
  final String title;
  final String category;
  final double price;
  final String gender;
  final String description;
  final List<CatalogMedia> media;
  final List<String> colors;
  final List<String> sizes;

  const CatalogProduct({
    required this.id,
    required this.title,
    required this.category,
    required this.price,
    required this.gender,
    required this.description,
    required this.media,
    required this.colors,
    required this.sizes,
  });
}

class BannerModel {
  final String id;
  final String title;
  final String subtitle;
  final String image;
  final String? ctaLink;
  final String? linkTarget;
  final bool isActive;
  final int sortOrder;

  const BannerModel({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.image,
    this.ctaLink,
    this.linkTarget,
    this.isActive = true,
    this.sortOrder = 0,
  });

  BannerModel copyWith({
    String? title,
    String? subtitle,
    String? image,
    String? ctaLink,
    String? linkTarget,
    bool? isActive,
    int? sortOrder,
  }) {
    return BannerModel(
      id: id,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      image: image ?? this.image,
      ctaLink: ctaLink ?? this.ctaLink,
      linkTarget: linkTarget ?? this.linkTarget,
      isActive: isActive ?? this.isActive,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  factory BannerModel.fromJson(Map<String, dynamic> json) {
    return BannerModel(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      subtitle: json['subtitle']?.toString() ?? '',
      image: json['image']?.toString() ?? '',
      ctaLink: json['cta_link']?.toString(),
      linkTarget: json['link_target']?.toString(),
      isActive: json['is_active'] != false,
      sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'subtitle': subtitle,
        'image': image,
        if (ctaLink != null) 'cta_link': ctaLink,
        if (linkTarget != null) 'link_target': linkTarget,
        'is_active': isActive,
        'sort_order': sortOrder,
      };
}

class OrderItem {
  final String productId;
  final String productName;
  final int quantity;
  final double price;
  final String image;

  const OrderItem({
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.price,
    required this.image,
  });

  factory OrderItem.fromJson(Map<String, dynamic> json) => OrderItem(
        productId: json['product_id']?.toString() ?? '',
        productName: json['product_name']?.toString() ?? '',
        quantity: (json['quantity'] as num?)?.toInt() ?? 1,
        price: (json['price'] as num?)?.toDouble() ?? 0,
        image: json['image']?.toString() ?? '',
      );

  Map<String, dynamic> toJson() => {
        'product_id': productId,
        'product_name': productName,
        'quantity': quantity,
        'price': price,
        'image': image,
      };
}

class OrderTimelineEvent {
  final String status;
  final String date;
  final String? note;

  const OrderTimelineEvent({
    required this.status,
    required this.date,
    this.note,
  });

  factory OrderTimelineEvent.fromJson(Map<String, dynamic> json) =>
      OrderTimelineEvent(
        status: json['status']?.toString() ?? 'placed',
        date: json['date']?.toString() ?? DateTime.now().toIso8601String(),
        note: json['note']?.toString(),
      );

  Map<String, dynamic> toJson() => {
        'status': status,
        'date': date,
        if (note != null) 'note': note,
      };
}

class OrderModel {
  final String id;
  final String userId;
  final String userName;
  final List<OrderItem> items;
  final double totalAmount;
  final String status;
  final String createdAt;
  final String shippingAddress;
  final String recipientName;
  final String recipientPhone;
  final String? notes;
  final List<OrderTimelineEvent> timeline;

  const OrderModel({
    required this.id,
    required this.userId,
    required this.userName,
    required this.items,
    required this.totalAmount,
    required this.status,
    required this.createdAt,
    required this.shippingAddress,
    required this.recipientName,
    required this.recipientPhone,
    this.notes,
    required this.timeline,
  });

  OrderModel copyWith({
    String? status,
    List<OrderTimelineEvent>? timeline,
  }) {
    return OrderModel(
      id: id,
      userId: userId,
      userName: userName,
      items: items,
      totalAmount: totalAmount,
      status: status ?? this.status,
      createdAt: createdAt,
      shippingAddress: shippingAddress,
      recipientName: recipientName,
      recipientPhone: recipientPhone,
      notes: notes,
      timeline: timeline ?? this.timeline,
    );
  }

  factory OrderModel.fromJson(Map<String, dynamic> json) => OrderModel(
        id: json['id']?.toString() ?? '',
        userId: json['user_id']?.toString() ?? '',
        userName: json['user_name']?.toString() ?? '',
        items: (json['items'] as List?)
                ?.whereType<Map>()
                .map((e) => OrderItem.fromJson(Map<String, dynamic>.from(e)))
                .toList() ??
            const [],
        totalAmount: (json['total_amount'] as num?)?.toDouble() ?? 0,
        status: json['status']?.toString() ?? 'placed',
        createdAt:
            json['created_at']?.toString() ?? DateTime.now().toIso8601String(),
        shippingAddress: json['shipping_address']?.toString() ?? '',
        recipientName: json['recipient_name']?.toString() ?? '',
        recipientPhone: json['recipient_phone']?.toString() ?? '',
        notes: json['notes']?.toString(),
        timeline: (json['timeline'] as List?)
                ?.whereType<Map>()
                .map((e) =>
                    OrderTimelineEvent.fromJson(Map<String, dynamic>.from(e)))
                .toList() ??
            const [],
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'user_name': userName,
        'items': items.map((e) => e.toJson()).toList(),
        'total_amount': totalAmount,
        'status': status,
        'created_at': createdAt,
        'shipping_address': shippingAddress,
        'recipient_name': recipientName,
        'recipient_phone': recipientPhone,
        if (notes != null) 'notes': notes,
        'timeline': timeline.map((e) => e.toJson()).toList(),
      };
}

class CustomRequestModel {
  final String id;
  final String userId;
  final String userName;
  final String? title;
  final String purpose;
  final String budget;
  final String description;
  final String recipientDetails;
  final String status;
  final double? quoteAmount;
  final String? quoteMessage;
  final String createdAt;

  const CustomRequestModel({
    required this.id,
    required this.userId,
    required this.userName,
    this.title,
    required this.purpose,
    required this.budget,
    required this.description,
    required this.recipientDetails,
    required this.status,
    this.quoteAmount,
    this.quoteMessage,
    required this.createdAt,
  });

  CustomRequestModel copyWith({
    String? status,
    double? quoteAmount,
    String? quoteMessage,
  }) {
    return CustomRequestModel(
      id: id,
      userId: userId,
      userName: userName,
      title: title,
      purpose: purpose,
      budget: budget,
      description: description,
      recipientDetails: recipientDetails,
      status: status ?? this.status,
      quoteAmount: quoteAmount ?? this.quoteAmount,
      quoteMessage: quoteMessage ?? this.quoteMessage,
      createdAt: createdAt,
    );
  }

  factory CustomRequestModel.fromJson(Map<String, dynamic> json) =>
      CustomRequestModel(
        id: json['id']?.toString() ?? '',
        userId: json['user_id']?.toString() ?? '',
        userName: json['user_name']?.toString() ?? '',
        title: json['title']?.toString(),
        purpose: json['purpose']?.toString() ?? '',
        budget: json['budget']?.toString() ?? '0',
        description: json['description']?.toString() ?? '',
        recipientDetails: json['recipient_details']?.toString() ?? '',
        status: json['status']?.toString() ?? 'new',
        quoteAmount: (json['quote_amount'] as num?)?.toDouble(),
        quoteMessage: json['quote_message']?.toString(),
        createdAt:
            json['created_at']?.toString() ?? DateTime.now().toIso8601String(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'user_name': userName,
        if (title != null) 'title': title,
        'purpose': purpose,
        'budget': budget,
        'description': description,
        'recipient_details': recipientDetails,
        'status': status,
        if (quoteAmount != null) 'quote_amount': quoteAmount,
        if (quoteMessage != null) 'quote_message': quoteMessage,
        'created_at': createdAt,
      };
}

class MessageAttachmentModel {
  final String id;
  final String path;
  final String? mimeType;

  const MessageAttachmentModel({
    required this.id,
    required this.path,
    this.mimeType,
  });

  factory MessageAttachmentModel.fromJson(Map<String, dynamic> json) =>
      MessageAttachmentModel(
        id: json['id']?.toString() ?? '',
        path: json['path']?.toString() ?? '',
        mimeType: json['mime_type']?.toString(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'path': path,
        if (mimeType != null) 'mime_type': mimeType,
      };
}

class ChatMessageModel {
  final String id;
  final String senderId;
  final String text;
  final String createdAt;
  final bool isSystem;
  final List<MessageAttachmentModel> attachments;

  const ChatMessageModel({
    required this.id,
    required this.senderId,
    required this.text,
    required this.createdAt,
    this.isSystem = false,
    this.attachments = const [],
  });

  factory ChatMessageModel.fromJson(Map<String, dynamic> json) {
    final rawText = json['text'] ?? json['content'];
    String normalizedText;
    if (rawText is Map) {
      normalizedText = rawText['text']?.toString() ?? rawText.toString();
    } else {
      normalizedText = rawText?.toString() ?? '';
    }

    final senderId = json['sender_id']?.toString() ??
        json['senderId']?.toString() ??
        'unknown';

    final attRaw = json['message_attachments'] ?? json['attachments'];
    final attachments = attRaw is List
        ? attRaw
            .whereType<Map>()
            .map((e) =>
                MessageAttachmentModel.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : const <MessageAttachmentModel>[];

    return ChatMessageModel(
      id: json['id']?.toString() ?? '',
      senderId: senderId,
      text: normalizedText,
      createdAt:
          json['created_at']?.toString() ?? DateTime.now().toIso8601String(),
      isSystem: json['is_system'] == true || senderId == 'system',
      attachments: attachments,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'sender_id': senderId,
        'text': text,
        'created_at': createdAt,
        'is_system': isSystem,
        if (attachments.isNotEmpty)
          'attachments': attachments.map((e) => e.toJson()).toList(),
      };
}

class ConversationModel {
  final String id;
  final String userId;
  final String userName;
  final String? title;
  final String? assignedTo;
  final String status;
  final List<ChatMessageModel> messages;
  final String lastMessageAt;
  final String? createdAt;
  final String? relatedOrderId;

  const ConversationModel({
    required this.id,
    required this.userId,
    required this.userName,
    this.title,
    this.assignedTo,
    required this.status,
    required this.messages,
    required this.lastMessageAt,
    this.createdAt,
    this.relatedOrderId,
  });

  ConversationModel copyWith({
    String? userName,
    String? title,
    String? assignedTo,
    String? status,
    List<ChatMessageModel>? messages,
    String? lastMessageAt,
  }) {
    return ConversationModel(
      id: id,
      userId: userId,
      userName: userName ?? this.userName,
      title: title ?? this.title,
      assignedTo: assignedTo ?? this.assignedTo,
      status: status ?? this.status,
      messages: messages ?? this.messages,
      lastMessageAt: lastMessageAt ?? this.lastMessageAt,
      createdAt: createdAt,
      relatedOrderId: relatedOrderId,
    );
  }

  factory ConversationModel.fromJson(Map<String, dynamic> json) {
    final msgsRaw = json['messages'];
    return ConversationModel(
      id: json['id']?.toString() ?? '',
      userId: json['user_id']?.toString() ?? 'unknown',
      userName: json['user_name']?.toString() ?? 'Customer',
      title: json['title']?.toString(),
      assignedTo: json['assigned_to']?.toString(),
      status: json['status']?.toString() ?? 'unassigned',
      messages: msgsRaw is List
          ? msgsRaw
              .whereType<Map>()
              .map((e) =>
                  ChatMessageModel.fromJson(Map<String, dynamic>.from(e)))
              .toList()
          : const [],
      lastMessageAt: json['last_message_at']?.toString() ??
          json['updated_at']?.toString() ??
          json['created_at']?.toString() ??
          DateTime.now().toIso8601String(),
      createdAt: json['created_at']?.toString(),
      relatedOrderId:
          json['related_order_id']?.toString() ?? json['order_id']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'user_name': userName,
        if (title != null) 'title': title,
        if (assignedTo != null) 'assigned_to': assignedTo,
        'status': status,
        'messages': messages.map((e) => e.toJson()).toList(),
        'last_message_at': lastMessageAt,
        if (createdAt != null) 'created_at': createdAt,
        if (relatedOrderId != null) 'related_order_id': relatedOrderId,
      };
}

class ActivityEventModel {
  final String id;
  final String type;
  final String description;
  final String? performerId;
  final String? performerName;
  final String createdAt;

  const ActivityEventModel({
    required this.id,
    required this.type,
    required this.description,
    this.performerId,
    this.performerName,
    required this.createdAt,
  });

  factory ActivityEventModel.fromJson(Map<String, dynamic> json) =>
      ActivityEventModel(
        id: json['id']?.toString() ?? '',
        type: json['type']?.toString() ?? 'event',
        description: json['description']?.toString() ?? '',
        performerId: json['performer_id']?.toString(),
        performerName: json['performer_name']?.toString(),
        createdAt:
            json['created_at']?.toString() ?? DateTime.now().toIso8601String(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type,
        'description': description,
        if (performerId != null) 'performer_id': performerId,
        if (performerName != null) 'performer_name': performerName,
        'created_at': createdAt,
      };
}

class CartItem {
  final String productId;
  final String name;
  final double price;
  final int quantity;
  final String? image;
  final String? color;
  final String? size;

  const CartItem({
    required this.productId,
    required this.name,
    required this.price,
    required this.quantity,
    this.image,
    this.color,
    this.size,
  });

  CartItem copyWith({int? quantity}) => CartItem(
        productId: productId,
        name: name,
        price: price,
        quantity: quantity ?? this.quantity,
        image: image,
        color: color,
        size: size,
      );
}

class DashboardKPIs {
  final int totalOrders;
  final int pendingEscalations;
  final double revenue;
  final int activeUsers;
  final int pendingRequests;
  final int totalBanners;
  final int onlineAssistants;
  final int totalAssistants;

  const DashboardKPIs({
    required this.totalOrders,
    required this.pendingEscalations,
    required this.revenue,
    required this.activeUsers,
    required this.pendingRequests,
    required this.totalBanners,
    required this.onlineAssistants,
    required this.totalAssistants,
  });
}
