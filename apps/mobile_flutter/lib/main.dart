import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:gifts_and_more/providers/auth_provider.dart';
import 'package:gifts_and_more/providers/cart_provider.dart';
import 'package:gifts_and_more/providers/theme_provider.dart';
import 'package:gifts_and_more/router/app_router.dart';
import 'package:gifts_and_more/services/supabase_service.dart';
import 'package:gifts_and_more/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseService.initializeIfConfigured();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => CartProvider()),
      ],
      child: const GiftsAndMoreApp(),
    ),
  );
}

class GiftsAndMoreApp extends StatefulWidget {
  const GiftsAndMoreApp({super.key});

  @override
  State<GiftsAndMoreApp> createState() => _GiftsAndMoreAppState();
}

class _GiftsAndMoreAppState extends State<GiftsAndMoreApp> {
  GoRouter? _router;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _router ??= buildAppRouter(context.read<AuthProvider>());
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final auth = context.watch<AuthProvider>();

    if (auth.loading) {
      return MaterialApp(
        title: 'Gifts & More',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: themeProvider.themeMode,
        home: const Scaffold(
          body: Center(
            child: CircularProgressIndicator(),
          ),
        ),
      );
    }

    return MaterialApp.router(
      title: 'Gifts & More',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeProvider.themeMode,
      routerConfig: _router!,
    );
  }
}
