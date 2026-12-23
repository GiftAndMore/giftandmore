import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:gifts_and_more/providers/auth_provider.dart';
import 'package:gifts_and_more/providers/theme_provider.dart';
import 'package:gifts_and_more/widgets/curved_header.dart';
import 'package:gifts_and_more/widgets/feedback_dialog.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final auth = context.watch<AuthProvider>();
    final themeProvider = context.watch<ThemeProvider>();

    final user = auth.currentUser;
    final userEmail = user?.email ?? 'Guest User';
    final userName =
        (user?.fullName.isNotEmpty == true) ? user!.fullName : userEmail.split('@').first;
    final initials = userName.length >= 2
        ? userName.substring(0, 2).toUpperCase()
        : userName.toUpperCase();

    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            CurvedHeader(
              radius: 30,
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 30),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 40,
                    backgroundColor: Colors.white,
                    child: Text(
                      initials,
                      style: TextStyle(
                        color: scheme.primary,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    userName,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    (auth.role?.value ?? '').toUpperCase(),
                    style: const TextStyle(
                      color: Color(0xFFE9D5FF),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Card(
                    child: Column(
                      children: [
                        ListTile(
                          leading: Icon(Icons.person_outline,
                              color: scheme.primary),
                          title: const Text('My Personal Info'),
                          subtitle: Text(userEmail),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => context.push('/profile/personal-info'),
                        ),
                        const Divider(),
                        ListTile(
                          leading: Icon(Icons.location_on_outlined,
                              color: scheme.primary),
                          title: const Text('Shipping Addresses'),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () {},
                        ),
                        const Divider(),
                        ListTile(
                          leading: Icon(Icons.shield_outlined,
                              color: scheme.primary),
                          title: const Text('Security Settings'),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => context.push('/profile/security'),
                        ),
                        const Divider(),
                        ListTile(
                          leading: Icon(Icons.credit_card_outlined,
                              color: scheme.primary),
                          title: const Text('Payment Methods'),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () {},
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Preferences',
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  Card(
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
                  Text(
                    'Management',
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  Card(
                    child: Column(
                      children: [
                        if (auth.isAdmin) ...[
                          ListTile(
                            leading: Icon(Icons.verified_user_outlined,
                                color: scheme.primary),
                            title: Text(
                              'Admin Dashboard',
                              style: TextStyle(
                                color: scheme.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            onTap: () => context.go('/admin-portal'),
                          ),
                          const Divider(),
                        ],
                        ListTile(
                          leading: Icon(Icons.inventory_2_outlined,
                              color: scheme.primary),
                          title: const Text('My Orders'),
                          onTap: () => context.go('/orders'),
                        ),
                        const Divider(),
                        ListTile(
                          leading: Icon(Icons.help_outline,
                              color: scheme.primary),
                          title: const Text('Help & Support'),
                          onTap: () => context.push('/chat'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                  OutlinedButton.icon(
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
                    icon: const Icon(Icons.logout),
                    label: const Text('Sign Out'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: scheme.error,
                      side: BorderSide(
                        color: themeProvider.isDarkMode
                            ? const Color(0xFF450A0A)
                            : const Color(0xFFFED7D7),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Version 1.0.5',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: scheme.outline),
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
