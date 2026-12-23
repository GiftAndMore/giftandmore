import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:gifts_and_more/models/models.dart';
import 'package:gifts_and_more/providers/auth_provider.dart';
import 'package:gifts_and_more/services/mock_store.dart';
import 'package:gifts_and_more/services/supabase_service.dart';
import 'package:gifts_and_more/widgets/smart_image.dart';

class AssistantBannersScreen extends StatefulWidget {
  const AssistantBannersScreen({super.key});

  @override
  State<AssistantBannersScreen> createState() => _AssistantBannersScreenState();
}

class _AssistantBannersScreenState extends State<AssistantBannersScreen> {
  List<BannerModel> _banners = [];
  bool _hasPermission = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final auth = context.read<AuthProvider>();
    final useLive = SupabaseService.isReady && !auth.isDemoSession;
    final userId = auth.currentUser?.id;
    final user = useLive
        ? (userId != null
            ? await SupabaseService.fetchProfileById(userId)
            : auth.currentUser)
        : (userId != null ? await MockStore.instance.getUser(userId) : null);
    final list = useLive
        ? (await SupabaseService.fetchBanners() ?? [])
        : await MockStore.instance.getBanners();
    if (!mounted) return;
    setState(() {
      _banners = list;
      _hasPermission = user?.hasTask(AssistantTasks.manageBanners) ?? false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Banners',
            style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
          itemCount: _banners.length,
          separatorBuilder: (_, _) => const SizedBox(height: 16),
          itemBuilder: (_, i) {
            final item = _banners[i];
            return Card(
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: _hasPermission
                    ? () async {
                        await context
                            .push('/assistant/manage-banners/${item.id}');
                        _load();
                      }
                    : null,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SmartImage(url: item.image, height: 150),
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.title,
                                  style: theme.textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),
                                Text(item.subtitle),
                              ],
                            ),
                          ),
                          Chip(label: Text(item.isActive ? 'Active' : 'Inactive')),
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
      floatingActionButton: _hasPermission
          ? FloatingActionButton.extended(
              onPressed: () async {
                await context.push('/assistant/manage-banners/new');
                _load();
              },
              icon: const Icon(Icons.add),
              label: const Text('New Banner'),
            )
          : null,
    );
  }
}
