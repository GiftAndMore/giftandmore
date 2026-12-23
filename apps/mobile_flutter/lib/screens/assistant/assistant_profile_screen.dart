import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import 'package:gifts_and_more/providers/auth_provider.dart';
import 'package:gifts_and_more/providers/theme_provider.dart';
import 'package:gifts_and_more/services/mock_store.dart';
import 'package:gifts_and_more/services/supabase_service.dart';
import 'package:gifts_and_more/widgets/curved_header.dart';
import 'package:gifts_and_more/widgets/feedback_dialog.dart';
import 'package:gifts_and_more/widgets/smart_image.dart';

class AssistantProfileScreen extends StatefulWidget {
  const AssistantProfileScreen({super.key});

  @override
  State<AssistantProfileScreen> createState() => _AssistantProfileScreenState();
}

class _AssistantProfileScreenState extends State<AssistantProfileScreen> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _picker = ImagePicker();
  String _avatar = '';
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().currentUser;
    if (user != null) {
      _nameCtrl.text = user.fullName;
      _emailCtrl.text = user.email;
      _avatar = user.avatar ?? '';
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    final auth = context.read<AuthProvider>();
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    if (!auth.isDemoSession && SupabaseService.isReady) {
      final url = await SupabaseService.uploadStoreImage(
        bytes,
        folder: 'avatars',
        ext: picked.name.split('.').lastOrNull ?? 'jpg',
        contentType: picked.mimeType ?? 'image/jpeg',
      );
      if (!mounted) return;
      if (url != null) {
        setState(() => _avatar = url);
      } else {
        await showFeedbackDialog(
          context,
          title: 'Upload Failed',
          message: 'Could not upload avatar.',
          type: FeedbackType.error,
        );
      }
      return;
    }
    if (!mounted) return;
    setState(() => _avatar = 'data:image/jpeg;base64,${base64Encode(bytes)}');
  }

  Future<void> _save() async {
    final auth = context.read<AuthProvider>();
    final id = auth.currentUser?.id;
    if (id == null) return;
    setState(() => _saving = true);
    if (!auth.isDemoSession && SupabaseService.isReady) {
      final ok = await SupabaseService.updateOwnProfile(
        fullName: _nameCtrl.text.trim(),
        avatarUrl: _avatar.isEmpty ? null : _avatar,
      );
      if (!mounted) return;
      if (!ok) {
        setState(() => _saving = false);
        await showFeedbackDialog(
          context,
          title: 'Error',
          message: 'Failed to update profile',
          type: FeedbackType.error,
        );
        return;
      }
      await auth.refreshUser();
      if (!mounted) return;
      setState(() => _saving = false);
      await showFeedbackDialog(
        context,
        title: 'Success',
        message: 'Profile updated successfully',
        type: FeedbackType.success,
      );
      return;
    }
    await MockStore.instance.updateUser(
      id,
      (u) => u.copyWith(fullName: _nameCtrl.text.trim(), avatar: _avatar),
    );
    await auth.refreshUser();
    if (!mounted) return;
    setState(() => _saving = false);
    await showFeedbackDialog(
      context,
      title: 'Success',
      message: 'Profile updated successfully',
      type: FeedbackType.success,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final auth = context.watch<AuthProvider>();
    final themeProvider = context.watch<ThemeProvider>();

    return Scaffold(
      body: Column(
        children: [
          CurvedHeader(
            useGradient: true,
            radius: 32,
            padding: const EdgeInsets.fromLTRB(8, 10, 20, 24),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () => context.pop(),
                    ),
                    Text(
                      'My Profile',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                GestureDetector(
                  onTap: _pickAvatar,
                  child: Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: scheme.surface,
                          shape: BoxShape.circle,
                        ),
                        child: ClipOval(
                          child: SmartImage(
                            url: _avatar,
                            width: 112,
                            height: 112,
                          ),
                        ),
                      ),
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: scheme.primary,
                        child: const Icon(Icons.camera_alt,
                            color: Colors.white, size: 18),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Card(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24)),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('Personal Information',
                            style: theme.textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _nameCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Full Name',
                            prefixIcon: Icon(Icons.person_outline),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _emailCtrl,
                          enabled: false,
                          decoration: const InputDecoration(
                            labelText: 'Email',
                            prefixIcon: Icon(Icons.email_outlined),
                          ),
                        ),
                        const SizedBox(height: 20),
                        FilledButton(
                          onPressed: _saving ? null : _save,
                          child: const Text('Save Changes'),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24)),
                  child: SwitchListTile(
                    secondary: Icon(
                      themeProvider.isDarkMode
                          ? Icons.dark_mode_outlined
                          : Icons.light_mode_outlined,
                      color: scheme.primary,
                    ),
                    title: const Text('Dark Mode'),
                    subtitle: const Text('Toggle app theme'),
                    value: themeProvider.isDarkMode,
                    onChanged: (_) => themeProvider.toggleTheme(),
                  ),
                ),
                const SizedBox(height: 24),
                Center(
                  child: TextButton(
                    onPressed: () async {
                      final confirmed = await showConfirmDialog(
                        context,
                        title: 'Sign Out',
                        message: 'Are you sure you want to sign out?',
                        confirmLabel: 'Sign Out',
                        destructive: true,
                      );
                      if (confirmed && context.mounted) {
                        await auth.signOut();
                        if (context.mounted) context.go('/auth/login');
                      }
                    },
                    child: Text(
                      'Sign Out',
                      style: TextStyle(
                        color: scheme.error,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
                Text(
                  'Version 1.0.0',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: scheme.outline),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
