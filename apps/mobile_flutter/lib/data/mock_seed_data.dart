import 'package:gifts_and_more/models/models.dart';

String _minutesAgo(int m) =>
    DateTime.now().subtract(Duration(minutes: m)).toIso8601String();

String _hoursAgo(int h) =>
    DateTime.now().subtract(Duration(hours: h)).toIso8601String();

List<AppUser> buildSeedUsers() {
  return [
    const AppUser(
      id: 'u1',
      email: 'user@admin.com',
      fullName: 'Super Admin',
      role: UserRole.admin,
      isBanned: false,
      createdAt: '2023-01-01T00:00:00Z',
      avatar: 'https://i.pravatar.cc/150?u=admin',
    ),
    AppUser(
      id: 'u2',
      email: 'sarah@assistant.com',
      fullName: 'Sarah Support',
      role: UserRole.assistant,
      isBanned: false,
      createdAt: '2023-02-01T00:00:00Z',
      assistantTasks: const [
        AssistantTasks.liveAgentSupport,
        AssistantTasks.updateOrders,
      ],
      assistantStatus: 'online',
      assistantEnabled: true,
      lastActive: _minutesAgo(3),
      avatar: 'https://i.pravatar.cc/150?u=sarah',
      activityLog: [
        AssistantActivityLog(
          id: 'alog-1',
          action: 'Replied to support chat',
          details: 'Conversation with Jane Smith about delivery address',
          timestamp: _minutesAgo(3),
        ),
        AssistantActivityLog(
          id: 'alog-2',
          action: 'Updated order status',
          details: 'Order #ord-1002 -> Processing',
          timestamp: _minutesAgo(25),
        ),
        AssistantActivityLog(
          id: 'alog-3',
          action: 'Joined support chat',
          details: 'Picked up conversation conv-2',
          timestamp: _minutesAgo(40),
        ),
        AssistantActivityLog(
          id: 'alog-4',
          action: 'Logged in',
          details: 'Session started',
          timestamp: _hoursAgo(1),
        ),
      ],
    ),
    AppUser(
      id: 'u3',
      email: 'mike@assistant.com',
      fullName: 'Mike Manager',
      role: UserRole.assistant,
      isBanned: false,
      createdAt: '2023-02-15T00:00:00Z',
      assistantTasks: const [
        AssistantTasks.manageProducts,
        AssistantTasks.manageBanners,
      ],
      assistantStatus: 'offline',
      assistantEnabled: true,
      lastActive: _hoursAgo(4),
      avatar: 'https://i.pravatar.cc/150?u=mike',
      activityLog: [
        AssistantActivityLog(
          id: 'alog-5',
          action: 'Updated product',
          details: 'Baby Hamper sales price changed to NGN 25,000',
          timestamp: _hoursAgo(4),
        ),
        AssistantActivityLog(
          id: 'alog-6',
          action: 'Updated banner',
          details: "Valentine's Special banner reactivated",
          timestamp: _hoursAgo(5),
        ),
        AssistantActivityLog(
          id: 'alog-7',
          action: 'Logged in',
          details: 'Session started',
          timestamp: _hoursAgo(5),
        ),
      ],
    ),
    AppUser(
      id: 'u_test_va',
      email: 'assistance@admin.com',
      fullName: 'Test Assistant',
      role: UserRole.assistant,
      isBanned: false,
      createdAt: '2023-02-16T00:00:00Z',
      assistantTasks: AssistantTasks.all,
      assistantStatus: 'online',
      avatar:
          'https://ui-avatars.com/api/?name=Test+Assistant&background=0D8ABC&color=fff',
      assistantEnabled: true,
      lastActive: _minutesAgo(10),
      activityLog: [
        AssistantActivityLog(
          id: 'alog-8',
          action: 'Updated order status',
          details: 'Order #ord-1004 -> Confirmed',
          timestamp: _minutesAgo(10),
        ),
        AssistantActivityLog(
          id: 'alog-9',
          action: 'Reviewed custom request',
          details: 'Baby Shower request from John Doe',
          timestamp: _minutesAgo(30),
        ),
        AssistantActivityLog(
          id: 'alog-10',
          action: 'Added product',
          details: 'New product submission: Party Gift Box',
          timestamp: _hoursAgo(2),
        ),
        AssistantActivityLog(
          id: 'alog-11',
          action: 'Logged in',
          details: 'Session started',
          timestamp: _hoursAgo(3),
        ),
      ],
    ),
    const AppUser(
      id: 'u4',
      email: 'john.doe@gmail.com',
      fullName: 'John Doe',
      role: UserRole.user,
      isBanned: false,
      createdAt: '2023-03-10T10:00:00Z',
      avatar: 'https://i.pravatar.cc/150?u=john',
    ),
    const AppUser(
      id: 'u5',
      email: 'jane.smith@yahoo.com',
      fullName: 'Jane Smith',
      role: UserRole.user,
      isBanned: false,
      createdAt: '2023-03-12T14:30:00Z',
      avatar: 'https://i.pravatar.cc/150?u=jane',
    ),
    const AppUser(
      id: 'u6',
      email: 'banned.guy@bad.com',
      fullName: 'Banned Guy',
      role: UserRole.user,
      isBanned: true,
      createdAt: '2023-04-01T09:00:00Z',
    ),
  ];
}

const Map<String, String> defaultSeedPasswords = {
  'u1': 'Admin',
  'u2': 'pass123',
  'u3': 'pass123',
  'u_test_va': 'Assistance',
  'u4': 'password',
  'u5': 'password',
};

const List<StoreProduct> seedProducts = [
  StoreProduct(
    id: 'p1',
    name: 'Luxury Rose Box',
    description: 'Red roses in a velvet box.',
    price: 45000,
    categories: ['Flowers'],
    tags: ['Romance', 'Anniversary', 'Women'],
    images: ['https://images.unsplash.com/photo-1518709268805-4e9042af9f23?w=500'],
    isActive: true,
    stock: 10,
  ),
  StoreProduct(
    id: 'p2',
    name: 'Teddy Bear XL',
    description: 'Giant cuddly teddy bear.',
    price: 25000,
    categories: ['Toys'],
    tags: ['Romance', 'Birthday', 'Baby', 'Kids'],
    images: ['https://images.unsplash.com/photo-1559454403-b8fb9850601f?w=500'],
    isActive: true,
    stock: 5,
  ),
  StoreProduct(
    id: 'p3',
    name: 'Gourmet Chocolate Set',
    description: 'Assorted swiss chocolates.',
    price: 15000,
    categories: ['Food'],
    tags: ['Birthday', 'Thank You'],
    images: ['https://images.unsplash.com/photo-1549007994-cb92caebd54b?w=500'],
    isActive: true,
    stock: 20,
  ),
  StoreProduct(
    id: 'p4',
    name: 'Spa Gift Basket',
    description: 'Relaxing spa essentials.',
    price: 35000,
    categories: ['Wellness'],
    tags: ['Self Care', 'Women', 'Mothers Day'],
    images: ['https://images.unsplash.com/photo-1515377905703-c4788e51af15?w=500'],
    isActive: true,
    stock: 8,
  ),
  StoreProduct(
    id: 'p5',
    name: "Men's Grooming Kit",
    description: 'Beard oil, comb, and wash.',
    price: 20000,
    categories: ['Wellness'],
    tags: ['Men', 'Fathers Day'],
    images: ['https://images.unsplash.com/photo-1621600411688-4be93cd68504?w=500'],
    isActive: true,
    stock: 15,
  ),
  StoreProduct(
    id: 'p6',
    name: 'Custom Engraved Watch',
    description: 'Classic timepiece.',
    price: 85000,
    categories: ['Accessories'],
    tags: ['Men', 'Anniversary', 'Wedding'],
    images: ['https://images.unsplash.com/photo-1524592094714-0f0654e20314?w=500'],
    isActive: true,
    stock: 3,
  ),
  StoreProduct(
    id: 'p7',
    name: 'Baby Hamper',
    description: 'Essentials for newborn.',
    price: 30000,
    salesPrice: 25000,
    categories: ['Baby'],
    tags: ['Baby', 'Shower'],
    images: ['https://images.unsplash.com/photo-1555255707-c07966088b7b?w=500'],
    isActive: true,
    stock: 12,
  ),
  StoreProduct(
    id: 'p8',
    name: 'Perfume Gift Set',
    description: 'Designer fragrance.',
    price: 55000,
    categories: ['Beauty'],
    tags: ['Women', 'Romance'],
    images: ['https://images.unsplash.com/photo-1541643600914-78b084683601?w=500'],
    isActive: true,
    stock: 6,
  ),
  StoreProduct(
    id: 'p9',
    name: 'Corporate Hamper',
    description: 'Office snacks and wine.',
    price: 60000,
    categories: ['Food'],
    tags: ['Corporate', 'Office event'],
    images: ['https://images.unsplash.com/photo-1595155829624-94943714b22c?w=500'],
    isActive: true,
    stock: 20,
  ),
  StoreProduct(
    id: 'p10',
    name: 'Wedding Favors (Bulk)',
    description: '50pcs mini candles.',
    price: 75000,
    categories: ['Decor'],
    tags: ['Wedding', 'Church event'],
    images: ['https://images.unsplash.com/photo-1566679056673-9828d15f2178?w=500'],
    isActive: true,
    stock: 2,
  ),
];

const List<BannerModel> seedBanners = [
  BannerModel(
    id: 'b1',
    title: "Valentine's Special",
    subtitle: 'Get 20% off red roses',
    image: 'https://images.unsplash.com/photo-1518199266791-5375a83190b9?w=800',
    linkTarget: 'Romance',
    isActive: true,
    sortOrder: 1,
  ),
  BannerModel(
    id: 'b2',
    title: 'New Arrivals',
    subtitle: 'Check out our latest gifts',
    image: 'https://images.unsplash.com/photo-1513885535751-8b9238bd345a?w=800',
    linkTarget: 'new',
    isActive: true,
    sortOrder: 2,
  ),
];

List<OrderModel> buildSeedOrders() {
  final nowIso = DateTime.now().toIso8601String();
  return [
    OrderModel(
      id: 'ord-1001',
      userId: 'u4',
      userName: 'John Doe',
      totalAmount: 45000,
      status: 'placed',
      createdAt: '2023-06-01T10:00:00Z',
      shippingAddress: '123 Lagos St',
      recipientName: 'Jane Doe',
      recipientPhone: '1234567890',
      items: [
        OrderItem(
          productId: 'p1',
          productName: 'Luxury Rose Box',
          quantity: 1,
          price: 45000,
          image: seedProducts[0].images[0],
        ),
      ],
      timeline: const [
        OrderTimelineEvent(status: 'placed', date: '2023-06-01T10:00:00Z'),
      ],
    ),
    OrderModel(
      id: 'ord-1002',
      userId: 'u5',
      userName: 'Jane Smith',
      totalAmount: 30000,
      status: 'processing',
      createdAt: '2023-05-28T09:30:00Z',
      shippingAddress: '456 Abuja Way',
      recipientName: 'Baby Smith',
      recipientPhone: '0987654321',
      items: [
        OrderItem(
          productId: 'p7',
          productName: 'Baby Hamper',
          quantity: 1,
          price: 30000,
          image: seedProducts[6].images[0],
        ),
      ],
      timeline: const [
        OrderTimelineEvent(status: 'placed', date: '2023-05-28T09:30:00Z'),
        OrderTimelineEvent(status: 'confirmed', date: '2023-05-28T10:00:00Z'),
        OrderTimelineEvent(status: 'processing', date: '2023-05-28T12:00:00Z'),
      ],
    ),
    OrderModel(
      id: 'ord-1003',
      userId: 'u4',
      userName: 'John Doe',
      totalAmount: 15000,
      status: 'delivered',
      createdAt: '2023-05-20T14:00:00Z',
      shippingAddress: '123 Lagos St',
      recipientName: 'John Doe',
      recipientPhone: '1234567890',
      items: [
        OrderItem(
          productId: 'p3',
          productName: 'Gourmet Chocolate Set',
          quantity: 1,
          price: 15000,
          image: seedProducts[2].images[0],
        ),
      ],
      timeline: const [
        OrderTimelineEvent(status: 'placed', date: '2023-05-20T14:00:00Z'),
        OrderTimelineEvent(status: 'delivered', date: '2023-05-22T16:00:00Z'),
      ],
    ),
    OrderModel(
      id: 'ord-1004',
      userId: 'u4',
      userName: 'John Doe',
      totalAmount: 85000,
      status: 'placed',
      createdAt: nowIso,
      shippingAddress: '789 Victoria Island',
      recipientName: 'John Doe',
      recipientPhone: '1234567890',
      items: [
        OrderItem(
          productId: 'p6',
          productName: 'Custom Engraved Watch',
          quantity: 1,
          price: 85000,
          image: seedProducts[5].images[0],
        ),
      ],
      timeline: [
        OrderTimelineEvent(
          status: 'placed',
          date: nowIso,
          note: 'Payment successful, awaiting confirmation',
        ),
      ],
    ),
  ];
}

List<CustomRequestModel> buildSeedRequests() {
  return [
    const CustomRequestModel(
      id: 'req-1',
      userId: 'u4',
      userName: 'John Doe',
      purpose: 'Wedding Anniversary',
      budget: '100000',
      description:
          'I want a huge bouquet of 100 roses and a diamond necklace replica.',
      recipientDetails: 'Wife',
      status: 'new',
      createdAt: '2023-06-02T08:00:00Z',
    ),
    const CustomRequestModel(
      id: 'req-2',
      userId: 'u5',
      userName: 'Jane Smith',
      purpose: 'Corporate',
      budget: '500000',
      description: '50 gift bags for office party.',
      recipientDetails: 'Staff',
      status: 'quoted',
      quoteAmount: 480000,
      quoteMessage: 'We can do this with premium snacks.',
      createdAt: '2023-06-01T11:00:00Z',
    ),
    CustomRequestModel(
      id: 'req-3',
      userId: 'u4',
      userName: 'John Doe',
      purpose: 'Baby Shower',
      budget: '75000',
      description: 'A neutral gender baby hamper with organic products.',
      recipientDetails: 'Sister',
      status: 'in_review',
      createdAt: DateTime.now().toIso8601String(),
    ),
  ];
}

const List<ConversationModel> seedConversations = [
  ConversationModel(
    id: 'conv-1',
    userId: 'u4',
    userName: 'John Doe',
    title: 'Support Chat',
    status: 'unassigned',
    lastMessageAt: '2023-06-02T10:30:00Z',
    messages: [
      ChatMessageModel(
        id: 'm1',
        senderId: 'u4',
        text: 'My order is delayed, please help!',
        createdAt: '2023-06-02T10:30:00Z',
      ),
    ],
  ),
  ConversationModel(
    id: 'conv-2',
    userId: 'u5',
    userName: 'Jane Smith',
    title: 'Order #ord-1002 Support',
    assignedTo: 'u2',
    status: 'assigned',
    lastMessageAt: '2023-06-02T11:15:00Z',
    relatedOrderId: 'ord-1002',
    messages: [
      ChatMessageModel(
        id: 'm1',
        senderId: 'u5',
        text: 'Can I change the delivery address?',
        createdAt: '2023-06-02T11:00:00Z',
      ),
      ChatMessageModel(
        id: 'm2',
        senderId: 'u2',
        text: 'Sure, what is the new address?',
        createdAt: '2023-06-02T11:15:00Z',
      ),
    ],
  ),
];

const List<ActivityEventModel> seedActivity = [
  ActivityEventModel(
    id: 'evt-1',
    type: 'order_placed',
    description: 'Order #ord-1001 placed by John Doe',
    createdAt: '2023-06-01T10:00:00Z',
  ),
  ActivityEventModel(
    id: 'evt-2',
    type: 'request_submitted',
    description: 'New Custom Request from Jane Smith',
    createdAt: '2023-06-01T11:00:00Z',
  ),
  ActivityEventModel(
    id: 'evt-3',
    type: 'support_escalated',
    description: 'Chat escalated by John Doe',
    createdAt: '2023-06-02T10:30:00Z',
  ),
  ActivityEventModel(
    id: 'evt-4',
    type: 'order_updated',
    description: 'Order #ord-1002 status updated to Processing',
    performerName: 'Sarah Support',
    createdAt: '2023-05-28T12:00:00Z',
  ),
];
