import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:gifts_and_more/models/models.dart';
import 'package:gifts_and_more/providers/auth_provider.dart';
import 'package:gifts_and_more/services/formatters.dart';
import 'package:gifts_and_more/services/mock_store.dart';
import 'package:gifts_and_more/services/supabase_service.dart';

class AdminRequestsScreen extends StatefulWidget {
  const AdminRequestsScreen({super.key});

  @override
  State<AdminRequestsScreen> createState() => _AdminRequestsScreenState();
}

class _AdminRequestsScreenState extends State<AdminRequestsScreen> {
  List<CustomRequestModel> _requests = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final isDemo = context.read<AuthProvider>().isDemoSession;
    final data = (!isDemo && SupabaseService.isReady)
        ? (await SupabaseService.fetchCustomRequests() ?? [])
        : await MockStore.instance.getRequests();
    data.sort((a, b) {
      final ad = DateTime.tryParse(a.createdAt) ?? DateTime(1970);
      final bd = DateTime.tryParse(b.createdAt) ?? DateTime(1970);
      return bd.compareTo(ad);
    });
    if (!mounted) return;
    setState(() {
      _requests = data;
      _loading = false;
    });
  }

  Color _statusBg(String status, ColorScheme scheme) {
    switch (status) {
      case 'new':
        return scheme.errorContainer;
      case 'in_review':
        return scheme.secondaryContainer;
      case 'quoted':
        return scheme.primaryContainer;
      case 'paid':
        return const Color(0xFFD1FAE5);
      default:
        return scheme.surfaceContainerHighest;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        title: const Text('Custom Requests',
            style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: _requests.isEmpty
                  ? ListView(
                      children: [
                        const SizedBox(height: 60),
                        Center(
                          child: Text('No requests found.',
                              style: TextStyle(color: scheme.onSurfaceVariant)),
                        ),
                      ],
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: _requests.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (_, i) {
                        final item = _requests[i];
                        return Card(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () async {
                              await context
                                  .push('/admin-portal/requests/${item.id}');
                              _load();
                            },
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          item.purpose,
                                          style: theme.textTheme.titleMedium
                                              ?.copyWith(
                                                  fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                      Chip(
                                        backgroundColor:
                                            _statusBg(item.status, scheme),
                                        label: Text(item.status),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text('User: ${item.userName}'),
                                  Text('Budget: ${item.budget}'),
                                  const SizedBox(height: 6),
                                  Text(
                                    formatDateShort(item.createdAt),
                                    style: theme.textTheme.bodySmall?.copyWith(
                                        color: scheme.onSurfaceVariant),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
    );
  }
}
