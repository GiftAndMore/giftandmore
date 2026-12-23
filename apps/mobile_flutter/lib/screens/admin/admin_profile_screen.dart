import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:gifts_and_more/providers/auth_provider.dart';
import 'package:gifts_and_more/providers/theme_provider.dart';
import 'package:gifts_and_more/widgets/curved_header.dart';
import 'package:gifts_and_more/widgets/feedback_dialog.dart';

class AdminProfileScreen extends StatelessWidget {
  const AdminProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final auth = context.watch<AuthProvider>();
    final themeProvider = context.watch<ThemeProvider>();

    final adminEmail = auth.currentUser?.email ?? 'admin@giftandmore.com';
    final adminName = auth.currentUser?.fullName.isNotEmpty == true
        ? auth.currentUser!.fullName
        : adminEmail.split('@').first;

    return Scaffold(
      body: Column(
        children: [
          CurvedHeader(
            useGradient: true,
            radius: 32,
            padding: const EdgeInsets.fromLTRB(8, 10, 20, 28),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: () => context.pop(),
                ),
                Text(
                  'Admin Profile',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Center(
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: scheme.surface,
                          shape: BoxShape.circle,
                        ),
                        child: CircleAvatar(
                          radius: 50,
                          backgroundColor: scheme.primaryContainer,
                          child: Text(
                            'AD',
                            style: TextStyle(
                              color: scheme.primary,
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(adminName,
                          style: theme.textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.bold)),
                      Text(adminEmail,
                          style: TextStyle(color: scheme.outline)),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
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
                const SizedBox(height: 28),
                Center(
                  child: TextButton(
                    onPressed: () async {
                      final confirmed = await showConfirmDialog(
                        context,
                        title: 'Sign Out',
                        message:
                            'Are you sure you want to sign out from Admin Portal?',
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
                const SizedBox(height: 12),
                Text(
                  'Admin Portal v1.0.0',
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
