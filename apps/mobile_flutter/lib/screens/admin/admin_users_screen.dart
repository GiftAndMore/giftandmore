import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:gifts_and_more/models/models.dart';
import 'package:gifts_and_more/providers/auth_provider.dart';
import 'package:gifts_and_more/services/formatters.dart';
import 'package:gifts_and_more/services/mock_store.dart';
import 'package:gifts_and_more/services/supabase_service.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  final _searchCtrl = TextEditingController();
  List<AppUser> _users = [];
  String _query = '';
  String _filter = 'all'; // 'all' | 'online' | 'offline'
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final isDemo = context.read<AuthProvider>().isDemoSession;
    final data = (!isDemo && SupabaseService.isReady)
        ? (await SupabaseService.fetchProfiles() ?? [])
        : await MockStore.instance.getUsers();
    if (!mounted) return;
    setState(() {
      _users = data;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final q = _query.trim().toLowerCase();

    final onlineCount = _users
        .where(
            (u) => u.role == UserRole.assistant && u.assistantStatus == 'online')
        .length;
    final offlineCount = _users
        .where(
            (u) => u.role == UserRole.assistant && u.assistantStatus != 'online')
        .length;

    final filtered = _users.where((u) {
      final matches = u.fullName.toLowerCase().contains(q) ||
          u.email.toLowerCase().contains(q);
      if (!matches) return false;
      if (_filter == 'online') {
        return u.role == UserRole.assistant && u.assistantStatus == 'online';
      }
      if (_filter == 'offline') {
        return u.role == UserRole.assistant && u.assistantStatus != 'online';
      }
      return true;
    }).toList();

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Users & Staff',
                      style: theme.textTheme.headlineMedium
                          ?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _searchCtrl,
                    onChanged: (v) => setState(() => _query = v),
                    decoration: const InputDecoration(
                      hintText: 'Search users...',
                      prefixIcon: Icon(Icons.search),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: [
                      ChoiceChip(
                        label: Text('All (${_users.length})'),
                        selected: _filter == 'all',
                        onSelected: (_) => setState(() => _filter = 'all'),
                      ),
                      ChoiceChip(
                        label: Text('Online ($onlineCount)'),
                        selected: _filter == 'online',
                        onSelected: (_) => setState(() => _filter = 'online'),
                      ),
                      ChoiceChip(
                        label: Text('Offline ($offlineCount)'),
                        selected: _filter == 'offline',
                        onSelected: (_) => setState(() => _filter = 'offline'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (_, i) {
                          final u = filtered[i];
                          final isAsst = u.role == UserRole.assistant;
                          final isOnline =
                              isAsst && u.assistantStatus == 'online';
                          final initials = u.fullName.length >= 2
                              ? u.fullName.substring(0, 2).toUpperCase()
                              : '?';
                          return Card(
                            child: ListTile(
                              leading: Stack(
                                children: [
                                  CircleAvatar(
                                    backgroundColor: u.role == UserRole.admin
                                        ? const Color(0xFF3B82F6)
                                        : isAsst
                                            ? const Color(0xFF8B5CF6)
                                            : const Color(0xFFE5E7EB),
                                    child: Text(
                                      initials,
                                      style: TextStyle(
                                        color: u.role == UserRole.user
                                            ? Colors.black87
                                            : Colors.white,
                                      ),
                                    ),
                                  ),
                                  if (isAsst)
                                    Positioned(
                                      right: 0,
                                      bottom: 0,
                                      child: Container(
                                        width: 12,
                                        height: 12,
                                        decoration: BoxDecoration(
                                          color: isOnline
                                              ? const Color(0xFF22C55E)
                                              : const Color(0xFF6B7280),
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                              color: scheme.surface, width: 2),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              title: Text(
                                u.fullName.isNotEmpty
                                    ? u.fullName
                                    : 'Unknown User',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(u.email),
                                  if (isAsst && isOnline)
                                    const Text(
                                      'Online now',
                                      style: TextStyle(
                                        color: Color(0xFF22C55E),
                                        fontSize: 11,
                                      ),
                                    )
                                  else if (isAsst && u.lastActive != null)
                                    Text(
                                      'Last seen: ${formatTimeAgo(u.lastActive)}',
                                      style: TextStyle(
                                        color: scheme.outline,
                                        fontSize: 11,
                                      ),
                                    ),
                                ],
                              ),
                              trailing: Chip(
                                visualDensity: VisualDensity.compact,
                                label: Text(
                                  u.role.value.toUpperCase(),
                                  style: const TextStyle(fontSize: 10),
                                ),
                              ),
                              onTap: () async {
                                await context
                                    .push('/admin-portal/users/${u.id}');
                                _load();
                              },
                            ),
                          );
                        },
                      ),
                    ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: scheme.primary,
        foregroundColor: Colors.white,
        onPressed: () async {
          await context.push('/admin-portal/users/create-assistant');
          _load();
        },
        icon: const Icon(Icons.person_add),
        label: const Text('New Assistant'),
      ),
    );
  }
}
