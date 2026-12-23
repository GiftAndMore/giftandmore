import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:gifts_and_more/models/models.dart';
import 'package:gifts_and_more/providers/auth_provider.dart';
import 'package:gifts_and_more/services/formatters.dart';
import 'package:gifts_and_more/services/mock_store.dart';
import 'package:gifts_and_more/services/supabase_service.dart';
import 'package:gifts_and_more/widgets/feedback_dialog.dart';

class AdminUserDetailScreen extends StatefulWidget {
  final String id;

  const AdminUserDetailScreen({super.key, required this.id});

  @override
  State<AdminUserDetailScreen> createState() => _AdminUserDetailScreenState();
}

class _AdminUserDetailScreenState extends State<AdminUserDetailScreen> {
  AppUser? _user;
  bool _loading = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  bool get _useLive =>
      SupabaseService.isReady && !context.read<AuthProvider>().isDemoSession;

  Future<void> _load() async {
    final data = _useLive
        ? await SupabaseService.fetchProfileById(widget.id)
        : await MockStore.instance.getUser(widget.id);
    if (!mounted) return;
    if (data == null) {
      setState(() => _loading = false);
      await showFeedbackDialog(
        context,
        title: 'Error',
        message: 'User not found',
        type: FeedbackType.error,
        actions: [FeedbackAction(text: 'OK', onPressed: () => context.pop())],
      );
      return;
    }
    setState(() {
      _user = data;
      _loading = false;
    });
  }

  Future<void> _updateRole(UserRole newRole) async {
    if (_user == null) return;
    setState(() => _busy = true);
    try {
      AppUser? updated;
      if (_useLive) {
        updated = await SupabaseService.updateProfileAdmin(
          id: _user!.id,
          role: newRole,
          assistantEnabled: newRole == UserRole.assistant ? true : null,
        );
      } else {
        updated = await MockStore.instance
            .updateUser(_user!.id, (u) => u.copyWith(role: newRole));
      }
      if (!mounted) return;
      setState(() => _user = updated ?? _user);
    } catch (e) {
      if (mounted) {
        await showFeedbackDialog(
          context,
          title: 'Error',
          message: e.toString(),
          type: FeedbackType.error,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggleBanned() async {
    if (_user == null) return;
    setState(() => _busy = true);
    try {
      final next = !_user!.isBanned;
      final updated = _useLive
          ? await SupabaseService.updateProfileAdmin(
              id: _user!.id,
              isBanned: next,
            )
          : await MockStore.instance
              .updateUser(_user!.id, (u) => u.copyWith(isBanned: next));
      if (!mounted) return;
      setState(() => _user = updated ?? _user);
    } catch (e) {
      if (mounted) {
        await showFeedbackDialog(
          context,
          title: 'Error',
          message: e.toString(),
          type: FeedbackType.error,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggleEnabled() async {
    if (_user == null) return;
    setState(() => _busy = true);
    try {
      final next = !_user!.assistantEnabled;
      AppUser? updated;
      if (_useLive) {
        updated = await SupabaseService.updateProfileAdmin(
          id: _user!.id,
          assistantEnabled: next,
        );
      } else {
        await MockStore.instance.toggleAssistantStatus(_user!.id, next);
        updated = await MockStore.instance.getUser(_user!.id);
      }
      if (!mounted) return;
      setState(() => _user = updated ?? _user);
    } catch (e) {
      if (mounted) {
        await showFeedbackDialog(
          context,
          title: 'Error',
          message: e.toString(),
          type: FeedbackType.error,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggleTask(String task) async {
    if (_user == null) return;
    setState(() => _busy = true);
    final tasks = List<String>.from(_user!.assistantTasks);
    if (tasks.contains(task)) {
      tasks.remove(task);
    } else {
      tasks.add(task);
    }
    try {
      final updated = _useLive
          ? await SupabaseService.updateProfileAdmin(
              id: _user!.id,
              assistantTasks: tasks,
            )
          : await MockStore.instance
              .updateUser(_user!.id, (u) => u.copyWith(assistantTasks: tasks));
      if (!mounted) return;
      setState(() => _user = updated ?? _user);
    } catch (e) {
      if (mounted) {
        await showFeedbackDialog(
          context,
          title: 'Error',
          message: e.toString(),
          type: FeedbackType.error,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resetPassword() async {
    if (_user == null) return;
    if (_useLive) {
      await showFeedbackDialog(
        context,
        title: 'Unavailable',
        message: 'Use Supabase Auth password reset for live accounts.',
        type: FeedbackType.info,
      );
      return;
    }
    final confirmed = await showConfirmDialog(
      context,
      title: 'Reset Password',
      message: 'Are you sure you want to reset the password for ${_user!.fullName}?',
      confirmLabel: 'Reset',
    );
    if (!confirmed || !mounted) return;
    setState(() => _busy = true);
    final newPass = await MockStore.instance.resetPassword(_user!.id);
    if (!mounted) return;
    setState(() => _busy = false);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Password Reset',
            textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('The new password for ${_user!.fullName} is:',
                textAlign: TextAlign.center),
            const SizedBox(height: 12),
            SelectableText(
              newPass,
              style: Theme.of(ctx).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Theme.of(ctx).colorScheme.primary,
                  ),
            ),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteUser() async {
    if (_user == null) return;
    if (_useLive) {
      await showFeedbackDialog(
        context,
        title: 'Unavailable',
        message: 'Deploy the admin_delete_user Edge Function to delete live accounts.',
        type: FeedbackType.info,
      );
      return;
    }
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete Account',
      message:
          'Are you sure you want to delete ${_user!.fullName}? This action cannot be undone.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    await MockStore.instance.deleteUser(_user!.id);
    if (mounted) context.pop();
  }

  IconData _activityIcon(String action) {
    final lower = action.toLowerCase();
    if (lower.contains('chat') || lower.contains('replied')) {
      return Icons.chat_bubble_outline;
    }
    if (lower.contains('order')) return Icons.inventory_2_outlined;
    if (lower.contains('product') || lower.contains('added')) {
      return Icons.shopping_bag_outlined;
    }
    if (lower.contains('banner')) return Icons.view_carousel_outlined;
    if (lower.contains('request') || lower.contains('reviewed')) {
      return Icons.auto_awesome_outlined;
    }
    if (lower.contains('login') || lower.contains('logged')) return Icons.login;
    return Icons.schedule;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final user = _user;
    if (user == null) return const SizedBox.shrink();

    final isAsst = user.role == UserRole.assistant;
    final isOnline = isAsst && user.assistantStatus == 'online';
    final initials = user.fullName.length >= 2
        ? user.fullName.substring(0, 2).toUpperCase()
        : '?';

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        title: const Text('User Details',
            style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: Column(
              children: [
                Stack(
                  children: [
                    CircleAvatar(
                      radius: 40,
                      backgroundColor: user.role == UserRole.admin
                          ? const Color(0xFF3B82F6)
                          : isAsst
                              ? const Color(0xFF8B5CF6)
                              : const Color(0xFFE5E7EB),
                      child: Text(
                        initials,
                        style: TextStyle(
                          fontSize: 24,
                          color: user.role == UserRole.user
                              ? Colors.black87
                              : Colors.white,
                        ),
                      ),
                    ),
                    if (isAsst)
                      Positioned(
                        right: 2,
                        bottom: 2,
                        child: Container(
                          width: 18,
                          height: 18,
                          decoration: BoxDecoration(
                            color: isOnline
                                ? const Color(0xFF22C55E)
                                : const Color(0xFF6B7280),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: theme.scaffoldBackgroundColor,
                              width: 3,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(user.fullName,
                    style: theme.textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.bold)),
                Text(user.email,
                    style: TextStyle(color: scheme.onSurfaceVariant)),
                if (isAsst) ...[
                  const SizedBox(height: 6),
                  Text(
                    isOnline
                        ? 'Online now'
                        : 'Last seen ${formatTimeAgo(user.lastActive)}',
                    style: TextStyle(
                      color: isOnline
                          ? const Color(0xFF22C55E)
                          : scheme.outline,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                PopupMenuButton<UserRole>(
                  onSelected: _busy ? null : _updateRole,
                  itemBuilder: (_) => UserRole.values
                      .map((r) => PopupMenuItem(
                            value: r,
                            child: Text(r.value.toUpperCase()),
                          ))
                      .toList(),
                  child: Chip(
                    avatar: const Icon(Icons.edit, size: 16),
                    label: Text(user.role.value.toUpperCase()),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Card(
            child: Column(
              children: [
                _row(context, 'User ID', user.id),
                const Divider(),
                _row(context, 'Created', formatDateShort(user.createdAt)),
                const Divider(),
                _row(
                  context,
                  'Status',
                  user.isBanned ? 'Banned' : 'Active',
                  valueColor: user.isBanned ? scheme.error : scheme.primary,
                ),
                const Divider(),
                SwitchListTile(
                  title: const Text('Banned'),
                  value: user.isBanned,
                  onChanged: _busy ? null : (_) => _toggleBanned(),
                ),
                if (isAsst) ...[
                  const Divider(),
                  _row(context, 'Last Active',
                      user.lastActive != null ? formatTimeAgo(user.lastActive) : 'Never'),
                ],
              ],
            ),
          ),
          if (isAsst) ...[
            const SizedBox(height: 20),
            Text('Assistant Settings',
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('Account Enabled',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    value: user.assistantEnabled,
                    onChanged: _busy ? null : (_) => _toggleEnabled(),
                  ),
                  const Divider(),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text('Permissions',
                          style: TextStyle(color: scheme.onSurfaceVariant)),
                    ),
                  ),
                  for (final task in AssistantTasks.all)
                    SwitchListTile(
                      dense: true,
                      title: Text(task.replaceAll('_', ' ')),
                      value: user.assistantTasks.contains(task),
                      onChanged: _busy ? null : (_) => _toggleTask(task),
                    ),
                  const Divider(),
                  TextButton(
                    onPressed: _busy ? null : _resetPassword,
                    child: const Text('Reset Password'),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 20),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: scheme.error,
              foregroundColor: scheme.onError,
            ),
            onPressed: _busy ? null : _deleteUser,
            icon: const Icon(Icons.delete_outline),
            label: const Text('Delete Account'),
          ),
          if (isAsst && user.activityLog.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text('Recent Activity (24h)',
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: [
                  for (var i = 0; i < user.activityLog.length; i++) ...[
                    ListTile(
                      leading: Icon(
                        _activityIcon(user.activityLog[i].action),
                        color: scheme.primary,
                      ),
                      title: Text(user.activityLog[i].action,
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(user.activityLog[i].details),
                      trailing: Text(
                        formatTimeAgo(user.activityLog[i].timestamp),
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: scheme.outline),
                      ),
                    ),
                    if (i < user.activityLog.length - 1) const Divider(),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _row(BuildContext context, String label, String value,
      {Color? valueColor}) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: scheme.onSurfaceVariant)),
          Text(value, style: TextStyle(color: valueColor)),
        ],
      ),
    );
  }
}
