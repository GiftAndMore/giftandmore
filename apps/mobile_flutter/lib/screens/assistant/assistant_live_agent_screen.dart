import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:gifts_and_more/models/models.dart';
import 'package:gifts_and_more/providers/auth_provider.dart';
import 'package:gifts_and_more/services/mock_store.dart';
import 'package:gifts_and_more/services/supabase_service.dart';

class AssistantLiveAgentScreen extends StatefulWidget {
  const AssistantLiveAgentScreen({super.key});

  @override
  State<AssistantLiveAgentScreen> createState() =>
      _AssistantLiveAgentScreenState();
}

class _AssistantLiveAgentScreenState extends State<AssistantLiveAgentScreen> {
  List<ConversationModel> _conversations = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final isDemo = context.read<AuthProvider>().isDemoSession;
    final all = (!isDemo && SupabaseService.isReady)
        ? (await SupabaseService.fetchConversations() ?? [])
        : await MockStore.instance.getConversations();
    if (!mounted) return;
    setState(() {
      _conversations = all;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Support Chats',
            style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading && _conversations.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : _conversations.isEmpty
                ? ListView(
                    children: const [
                      SizedBox(height: 80),
                      Center(child: Text('No active conversations')),
                    ],
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
                    itemCount: _conversations.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (_, i) {
                      final item = _conversations[i];
                      final lastText = item.messages.isNotEmpty
                          ? item.messages.last.text
                          : '';
                      return Card(
                        child: ListTile(
                          leading: const Icon(Icons.person_outline),
                          title: Text(item.userName),
                          subtitle: Text(
                            lastText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: Chip(
                            visualDensity: VisualDensity.compact,
                            backgroundColor: item.status == 'unassigned'
                                ? scheme.errorContainer
                                : scheme.primaryContainer,
                            label: Text(
                              item.status.toUpperCase(),
                              style: const TextStyle(fontSize: 10),
                            ),
                          ),
                          onTap: () async {
                            await context
                                .push('/assistant/live-agent/${item.id}');
                            _load();
                          },
                        ),
                      );
                    },
                  ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _load,
        child: const Icon(Icons.refresh),
      ),
    );
  }
}
