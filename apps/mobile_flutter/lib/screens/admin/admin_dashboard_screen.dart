import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:gifts_and_more/models/models.dart';
import 'package:gifts_and_more/providers/auth_provider.dart';
import 'package:gifts_and_more/services/formatters.dart';
import 'package:gifts_and_more/services/mock_store.dart';
import 'package:gifts_and_more/services/supabase_service.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  DashboardKPIs? _kpis;
  List<ActivityEventModel> _activity = [];
  List<AppUser> _onlineAssistants = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final isDemo = context.read<AuthProvider>().isDemoSession;
    if (!isDemo && SupabaseService.isReady) {
      final live = await SupabaseService.fetchAdminDashboardData();
      if (!mounted) return;
      if (live != null) {
        setState(() {
          _kpis = live.kpis;
          _activity = live.activity;
          _onlineAssistants = live.onlineAssistants;
          _loading = false;
        });
        return;
      }
    }
    final results = await Future.wait([
      MockStore.instance.getKPIs(),
      MockStore.instance.getActivity(),
      MockStore.instance.getAssistants(),
    ]);
    if (!mounted) return;
    final assistants = results[2] as List<AppUser>;
    setState(() {
      _kpis = results[0] as DashboardKPIs;
      _activity = (results[1] as List<ActivityEventModel>).take(10).toList();
      _onlineAssistants =
          assistants.where((a) => a.assistantStatus == 'online').toList();
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    if (_loading || _kpis == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final k = _kpis!;

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadData,
          child: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Dashboard',
                          style: theme.textTheme.headlineMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          'Welcome back, Admin',
                          style: TextStyle(color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                    IconButton(
                      icon: Icon(Icons.account_circle,
                          color: scheme.primary, size: 32),
                      onPressed: () => context.push('/admin-portal/profile'),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.25,
                  children: [
                    _KpiCard(
                      title: 'Total Orders',
                      value: '${k.totalOrders}',
                      icon: Icons.inventory_2,
                      color: const Color(0xFF3B82F6),
                      onView: () => context.go('/admin-portal/orders'),
                    ),
                    _KpiCard(
                      title: 'Revenue',
                      value: '₦${(k.revenue / 1000).toStringAsFixed(1)}k',
                      icon: Icons.payments_outlined,
                      color: const Color(0xFF10B981),
                    ),
                    _KpiCard(
                      title: 'Pending Support',
                      value: '${k.pendingEscalations}',
                      icon: Icons.support_agent,
                      color: const Color(0xFFF59E0B),
                      onView: () => context.go('/admin-portal/support'),
                    ),
                    _KpiCard(
                      title: 'Banners',
                      value: '${k.totalBanners}',
                      icon: Icons.view_carousel,
                      color: const Color(0xFFEC4899),
                      onView: () => context.push('/admin-portal/banners'),
                    ),
                    _KpiCard(
                      title: 'New Requests',
                      value: '${k.pendingRequests}',
                      icon: Icons.auto_awesome,
                      color: const Color(0xFF8B5CF6),
                      onView: () => context.push('/admin-portal/requests'),
                    ),
                    _KpiCard(
                      title: 'Assistants',
                      value: '${k.onlineAssistants}/${k.totalAssistants}',
                      icon: Icons.verified_user,
                      color: const Color(0xFF06B6D4),
                      onView: () => context.go('/admin-portal/users'),
                    ),
                  ],
                ),
              ),
              if (_onlineAssistants.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                  child: Card(
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Online Now',
                                  style: theme.textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.bold)),
                              Row(
                                children: [
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: const BoxDecoration(
                                      color: Color(0xFF22C55E),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    '${_onlineAssistants.length} active',
                                    style: const TextStyle(
                                      color: Color(0xFF22C55E),
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const Divider(),
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Wrap(
                            spacing: 14,
                            runSpacing: 10,
                            children: _onlineAssistants.map((a) {
                              final label = a.fullName.length >= 2
                                  ? a.fullName.substring(0, 2).toUpperCase()
                                  : '?';
                              return SizedBox(
                                width: 64,
                                child: Column(
                                  children: [
                                    Stack(
                                      children: [
                                        CircleAvatar(
                                          backgroundColor:
                                              const Color(0xFF8B5CF6),
                                          child: Text(label,
                                              style: const TextStyle(
                                                  color: Colors.white)),
                                        ),
                                        Positioned(
                                          right: 0,
                                          bottom: 0,
                                          child: Container(
                                            width: 12,
                                            height: 12,
                                            decoration: BoxDecoration(
                                              color: const Color(0xFF22C55E),
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                color: scheme.surface,
                                                width: 2,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      a.fullName.split(' ').first,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 11),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                child: Card(
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Recent Activity',
                                style: theme.textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.bold)),
                            TextButton(
                              onPressed: _loadData,
                              child: const Text('Refresh'),
                            ),
                          ],
                        ),
                      ),
                      const Divider(),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: _activity
                              .map((evt) => Padding(
                                    padding: const EdgeInsets.only(bottom: 14),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 8,
                                          height: 8,
                                          decoration: BoxDecoration(
                                            color: scheme.primary,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                evt.description,
                                                style: const TextStyle(
                                                    fontWeight: FontWeight.w600),
                                              ),
                                              Text(
                                                formatDateTime(evt.createdAt),
                                                style: theme.textTheme.bodySmall
                                                    ?.copyWith(
                                                        color: scheme
                                                            .onSurfaceVariant),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ))
                              .toList(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final VoidCallback? onView;

  const _KpiCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    this.onView,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onView,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          value,
                          style: theme.textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: color,
                    child: Icon(icon, color: Colors.white, size: 18),
                  ),
                ],
              ),
              if (onView != null)
                Text(
                  'View',
                  style: TextStyle(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
