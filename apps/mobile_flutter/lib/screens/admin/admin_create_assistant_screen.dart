import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:gifts_and_more/models/models.dart';
import 'package:gifts_and_more/providers/auth_provider.dart';
import 'package:gifts_and_more/services/mock_store.dart';
import 'package:gifts_and_more/services/supabase_service.dart';
import 'package:gifts_and_more/widgets/feedback_dialog.dart';

class AdminCreateAssistantScreen extends StatefulWidget {
  const AdminCreateAssistantScreen({super.key});

  @override
  State<AdminCreateAssistantScreen> createState() =>
      _AdminCreateAssistantScreenState();
}

class _AdminCreateAssistantScreenState
    extends State<AdminCreateAssistantScreen> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  final Set<String> _selectedTasks = {AssistantTasks.liveAgentSupport};
  bool _showPass = false;
  bool _showConfirm = false;
  bool _loading = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final name = _nameCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text;
    final confirm = _confirmCtrl.text;

    if (name.isEmpty || email.isEmpty || pass.isEmpty || confirm.isEmpty) {
      await showFeedbackDialog(
        context,
        title: 'Error',
        message: 'Please fill in all required fields',
        type: FeedbackType.error,
      );
      return;
    }
    if (pass != confirm) {
      await showFeedbackDialog(
        context,
        title: 'Error',
        message: 'Passwords do not match',
        type: FeedbackType.error,
      );
      return;
    }
    if (pass.length < 6) {
      await showFeedbackDialog(
        context,
        title: 'Error',
        message: 'Password must be at least 6 characters',
        type: FeedbackType.error,
      );
      return;
    }

    setState(() => _loading = true);
    final isDemo = context.read<AuthProvider>().isDemoSession;
    if (!isDemo && SupabaseService.isReady) {
      setState(() => _loading = false);
      await showFeedbackDialog(
        context,
        title: 'Live Account Creation',
        message:
            'Have the user sign up first, then promote them to Assistant from User Details.',
        type: FeedbackType.info,
      );
      return;
    }
    await MockStore.instance.createAssistant(
      email: email,
      fullName: name,
      tasks: _selectedTasks.toList(),
      password: pass,
    );
    if (!mounted) return;
    setState(() => _loading = false);

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        final scheme = Theme.of(ctx).colorScheme;
        return AlertDialog(
          title: const Column(
            children: [
              Icon(Icons.check_circle, color: Color(0xFF10B981), size: 48),
              SizedBox(height: 8),
              Text('Account Created!',
                  style: TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          content: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: scheme.secondaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Email Address',
                    style: Theme.of(ctx).textTheme.labelSmall),
                SelectableText(email,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                Text('Password', style: Theme.of(ctx).textTheme.labelSmall),
                Row(
                  children: [
                    Expanded(
                      child: SelectableText(
                        pass,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: scheme.primary,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.copy, color: scheme.primary),
                      onPressed: () {
                        Clipboard.setData(ClipboardData(
                            text: 'Email: $email\nPassword: $pass'));
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          const SnackBar(content: Text('Copied')),
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Done & Close'),
            ),
          ],
        );
      },
    );
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        title: const Text('Create Assistant',
            style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextField(
            controller: _nameCtrl,
            decoration: const InputDecoration(labelText: 'Full Name *'),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _emailCtrl,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Email Address *'),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _passCtrl,
            obscureText: !_showPass,
            decoration: InputDecoration(
              labelText: 'Password *',
              suffixIcon: IconButton(
                icon:
                    Icon(_showPass ? Icons.visibility_off : Icons.visibility),
                onPressed: () => setState(() => _showPass = !_showPass),
              ),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _confirmCtrl,
            obscureText: !_showConfirm,
            decoration: InputDecoration(
              labelText: 'Confirm Password *',
              suffixIcon: IconButton(
                icon: Icon(
                    _showConfirm ? Icons.visibility_off : Icons.visibility),
                onPressed: () => setState(() => _showConfirm = !_showConfirm),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Permissions & Tasks',
            style: theme.textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: AssistantTasks.all
                  .map(
                    (task) => CheckboxListTile(
                      title: Text(AssistantTasks.labels[task] ?? task),
                      value: _selectedTasks.contains(task),
                      onChanged: (checked) {
                        setState(() {
                          if (checked == true) {
                            _selectedTasks.add(task);
                          } else {
                            _selectedTasks.remove(task);
                          }
                        });
                      },
                    ),
                  )
                  .toList(),
            ),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _loading ? null : _create,
            child: _loading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Create Account'),
          ),
        ],
      ),
    );
  }
}
