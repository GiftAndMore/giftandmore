import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:gifts_and_more/models/models.dart';
import 'package:gifts_and_more/providers/auth_provider.dart';
import 'package:gifts_and_more/services/formatters.dart';
import 'package:gifts_and_more/services/mock_store.dart';
import 'package:gifts_and_more/services/supabase_service.dart';
import 'package:gifts_and_more/widgets/curved_header.dart';
import 'package:gifts_and_more/widgets/smart_image.dart';

class AssistantDashboardScreen extends StatefulWidget {
  const AssistantDashboardScreen({super.key});

  @override
  State<AssistantDashboardScreen> createState() =>
      _AssistantDashboardScreenState();
}

class _AssistantDashboardScreenState extends State<AssistantDashboardScreen> {
  AppUser? _profile;
  List<ActivityEventModel> _activities = [];
  int _assignedChats = 0;
  int _assignedOrders = 0;
  int _pendingRequests = 0;
  int _products = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final auth = context.read<AuthProvider>();
    final userId = auth.currentUser?.id;
    if (userId == null) return;

    if (!auth.isDemoSession && SupabaseService.isReady) {
      await SupabaseService.updateOwnProfile(status: 'online');
      final results = await Future.wait<dynamic>([
        SupabaseService.fetchProfileById(userId),
        SupabaseService.fetchOrders(),
        SupabaseService.fetchConversations(),
        SupabaseService.fetchCustomRequests(),
        SupabaseService.fetchProducts(),
        SupabaseService.fetchAdminDashboardData(),
      ]);
      if (!mounted) return;
      final user = (results[0] as AppUser?) ?? auth.currentUser;
      final orders = (results[1] as List<OrderModel>?) ?? const <OrderModel>[];
      final chats = (results[2] as List<ConversationModel>?) ??
          const <ConversationModel>[];
      final reqs = (results[3] as List<CustomRequestModel>?) ??
          const <CustomRequestModel>[];
      final prods =
          (results[4] as List<StoreProduct>?) ?? const <StoreProduct>[];
      final dash = results[5] as ({
        DashboardKPIs kpis,
        List<ActivityEventModel> activity,
        List<AppUser> onlineAssistants,
      })?;
      setState(() {
        _profile = user;
        _assignedOrders = orders
            .where((o) => o.status == 'processing' || o.status == 'confirmed')
            .length;
        _assignedChats = chats.where((c) => c.status != 'resolved').length;
        _pendingRequests = reqs.where((r) => r.status == 'new').length;
        _products = prods.length;
        _activities = dash?.activity ?? const [];
        _loading = false;
      });
      return;
    }

    await MockStore.instance.setAvailability(userId, 'online');
    final results = await Future.wait([
      MockStore.instance.getUser(userId),
      MockStore.instance.getOrders(),
      MockStore.instance.getConversations(),
      MockStore.instance.getRequests(),
      MockStore.instance.getProducts(),
      MockStore.instance.getActivity(),
    ]);

    if (!mounted) return;
    final user = results[0] as AppUser?;
    final orders = results[1] as List<OrderModel>;
    final chats = results[2] as List<ConversationModel>;
    final reqs = results[3] as List<CustomRequestModel>;
    final prods = results[4] as List<StoreProduct>;
    final act = results[5] as List<ActivityEventModel>;

    setState(() {
      _profile = user;
      _assignedOrders = orders
          .where((o) => o.status == 'processing' || o.status == 'confirmed')
          .length;
      _assignedChats = chats.where((c) => c.status == 'unassigned').length;
      _pendingRequests = reqs.where((r) => r.status == 'new').length;
      _products = prods.length;
      _activities = act.take(10).toList();
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    if (_loading && _profile == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final user = _profile;
    final firstName = (user?.fullName ?? 'Assistant').split(' ').first;
    bool hasPerm(String task) => user?.hasTask(task) ?? false;

    final statWidgets = <Widget>[
      if (hasPerm(AssistantTasks.liveAgentSupport))
        _StatTile(
          icon: Icons.headset_mic,
          label: 'Support Chats',
          value: '$_assignedChats',
          color: const Color(0xFF8B5CF6),
          onTap: () => context.go('/assistant/live-agent'),
        ),
      if (hasPerm(AssistantTasks.updateOrders))
        _StatTile(
          icon: Icons.inventory_2,
          label: 'Active Orders',
          value: '$_assignedOrders',
          color: const Color(0xFFF59E0B),
          onTap: () => context.go('/assistant/orders'),
        ),
      if (hasPerm(AssistantTasks.manageCustomRequests))
        _StatTile(
          icon: Icons.assignment,
          label: 'Requests',
          value: '$_pendingRequests',
          color: const Color(0xFFEC4899),
          onTap: () => context.go('/assistant/requests'),
        ),
      if (hasPerm(AssistantTasks.addProducts) ||
          hasPerm(AssistantTasks.manageProducts))
        _StatTile(
          icon: Icons.local_offer,
          label: 'Products',
          value: '$_products',
          color: const Color(0xFF10B981),
          onTap: () => context.go('/assistant/products'),
        ),
    ];

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            CurvedHeader(
              useGradient: true,
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Dashboard',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Welcome, $firstName',
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                  GestureDetector(
                    onTap: () async {
                      await context.push('/assistant/profile');
                      _loadData();
                    },
                    child: Stack(
                      children: [
                        ClipOval(
                          child: SmartImage(
                            url: user?.avatar,
                            width: 44,
                            height: 44,
                          ),
                        ),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Container(
                            width: 14,
                            height: 14,
                            decoration: BoxDecoration(
                              color: const Color(0xFF22C55E),
                              shape: BoxShape.circle,
                              border:
                                  Border.all(color: Colors.white, width: 2.2),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (statWidgets.isNotEmpty)
                    GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 1.25,
                      children: statWidgets,
                    ),
                  const SizedBox(height: 20),
                  Text(
                    'Access Rights',
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: (user?.assistantTasks ?? const [])
                        .map((t) => Chip(
                              avatar: Icon(Icons.verified_user,
                                  size: 16, color: scheme.primary),
                              label: Text(
                                AssistantTasks.format(t),
                                style: const TextStyle(fontSize: 11),
                              ),
                            ))
                        .toList(),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Recent Activity',
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Card(
                    child: _activities.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.all(20),
                            child: Center(child: Text('No recent activity')),
                          )
                        : Column(
                            children: [
                              for (var i = 0; i < _activities.length; i++) ...[
                                ListTile(
                                  leading: Icon(
                                    _activities[i].type.contains('order')
                                        ? Icons.inventory_2_outlined
                                        : _activities[i]
                                                .type
                                                .contains('product')
                                            ? Icons.local_offer_outlined
                                            : _activities[i]
                                                    .type
                                                    .contains('assistant')
                                                ? Icons.person_outline
                                                : Icons.notifications_outlined,
                                    color: scheme.primary,
                                  ),
                                  title: Text(
                                    _activities[i].description,
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                  subtitle: Text(
                                    formatDateTime(_activities[i].createdAt),
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                ),
                                if (i < _activities.length - 1) const Divider(),
                              ],
                            ],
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

class _StatTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final VoidCallback onTap;

  const _StatTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(height: 8),
              Text(
                value,
                style: theme.textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
