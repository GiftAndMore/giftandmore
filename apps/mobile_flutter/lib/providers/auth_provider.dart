import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:gifts_and_more/data/mock_seed_data.dart';
import 'package:gifts_and_more/models/models.dart';
import 'package:gifts_and_more/services/mock_store.dart';
import 'package:gifts_and_more/services/supabase_service.dart';

class AuthProvider extends ChangeNotifier {
  AppUser? _user;
  bool _loading = true;
  bool _isDemoSession = false;
  bool _passwordRecoveryPending = false;
  StreamSubscription<AuthState>? _authSub;

  static final Set<String> _demoEmails = buildSeedUsers()
      .where((u) =>
          defaultSeedPasswords.containsKey(u.id) &&
          u.email.toLowerCase() != 'user@admin.com')
      .map((u) => u.email.toLowerCase())
      .toSet();

  AppUser? get currentUser => _user;
  UserRole? get role => _user?.role;
  bool get isAuthenticated => _user != null;
  bool get isDemoSession => _isDemoSession;
  bool get isAdmin => _user?.role == UserRole.admin;
  bool get isAssistant =>
      _user?.role == UserRole.assistant || _user?.role == UserRole.admin;
  bool get isStrictAssistant => _user?.role == UserRole.assistant;
  bool get passwordRecoveryPending => _passwordRecoveryPending;
  bool get loading => _loading;

  AuthProvider() {
    _init();
  }

  Future<void> _init() async {
    await MockStore.instance.ensureInitialized();
    final client = SupabaseService.client;
    if (client != null) {
      _authSub = client.auth.onAuthStateChange.listen(_handleAuthChange);
      final supaUser = client.auth.currentUser;
      if (supaUser != null) {
        _user = await SupabaseService.fetchProfile(supaUser);
        _isDemoSession = false;
      }
    }
    _loading = false;
    notifyListeners();
  }

  Future<void> _handleAuthChange(AuthState state) async {
    final event = state.event;
    final sessionUser = state.session?.user;

    if (event == AuthChangeEvent.passwordRecovery) {
      _passwordRecoveryPending = true;
      if (sessionUser != null) {
        _user = await SupabaseService.fetchProfile(sessionUser);
        _isDemoSession = false;
      }
      notifyListeners();
      return;
    }

    if (event == AuthChangeEvent.signedOut) {
      if (!_isDemoSession) {
        _user = null;
        _passwordRecoveryPending = false;
        notifyListeners();
      }
      return;
    }

    if (sessionUser != null &&
        (event == AuthChangeEvent.signedIn ||
            event == AuthChangeEvent.tokenRefreshed ||
            event == AuthChangeEvent.userUpdated)) {
      _user = await SupabaseService.fetchProfile(sessionUser);
      _isDemoSession = false;
      notifyListeners();
    }
  }

  void clearPasswordRecovery() {
    if (!_passwordRecoveryPending) return;
    _passwordRecoveryPending = false;
    notifyListeners();
  }

  Future<({String? error, AppUser? user})> signIn(
    String email,
    String password, {
    UserRole? requiredRole,
  }) async {
    final normalizedEmail = email.trim();
    final isDemoEmail = _demoEmails.contains(normalizedEmail.toLowerCase());
    final client = SupabaseService.client;

    if (client != null) {
      try {
        final res = await client.auth.signInWithPassword(
          email: normalizedEmail,
          password: password,
        );
        final supaUser = res.user;
        if (supaUser != null) {
          final profile = await SupabaseService.fetchProfile(supaUser);
          if (profile != null) {
            if (requiredRole != null && profile.role != requiredRole) {
              await client.auth.signOut();
              return (
                error: requiredRole == UserRole.admin
                    ? 'This portal is for Administrators only.'
                    : 'This portal is for Assistants only.',
                user: null,
              );
            }
            _user = profile;
            _isDemoSession = false;
            notifyListeners();
            return (error: null, user: _user);
          }
        }
      } on AuthException catch (e) {
        if (!isDemoEmail) {
          return (error: e.message, user: null);
        }
      } catch (_) {
        if (!isDemoEmail) {
          return (error: 'Unable to sign in right now.', user: null);
        }
      }
    }

    final user =
        await MockStore.instance.verifyCredentials(normalizedEmail, password);
    if (user == null) {
      return (error: 'Invalid email or password', user: null);
    }
    if (user.role == UserRole.assistant && !user.assistantEnabled) {
      return (error: 'Account disabled. Contact admin.', user: null);
    }
    if (requiredRole != null && user.role != requiredRole) {
      if (requiredRole == UserRole.admin) {
        return (error: 'This portal is for Administrators only.', user: null);
      }
      if (requiredRole == UserRole.assistant) {
        return (error: 'This portal is for Assistants only.', user: null);
      }
      return (error: 'Please log in via the appropriate portal.', user: null);
    }

    if (user.role == UserRole.assistant) {
      await MockStore.instance.setAvailability(user.id, 'online');
    }

    _user = await MockStore.instance.getUser(user.id) ?? user;
    _isDemoSession = true;
    notifyListeners();
    return (error: null, user: _user);
  }

  Future<({String? error, AppUser? user, bool needsEmailConfirmation})> signUp({
    required String email,
    required String password,
    required String fullName,
    required String username,
  }) async {
    final client = SupabaseService.client;
    if (client != null) {
      try {
        final res = await client.auth.signUp(
          email: email.trim(),
          password: password,
          data: {
            'full_name': fullName.trim(),
            'username': username.trim(),
          },
        );
        final supaUser = res.user;
        if (supaUser != null && res.session != null) {
          _user = await SupabaseService.fetchProfile(supaUser);
          _isDemoSession = false;
          notifyListeners();
          return (error: null, user: _user, needsEmailConfirmation: false);
        }
        return (error: null, user: null, needsEmailConfirmation: true);
      } on AuthException catch (e) {
        return (error: e.message, user: null, needsEmailConfirmation: false);
      } catch (e) {
        return (
          error: e.toString(),
          user: null,
          needsEmailConfirmation: false,
        );
      }
    }

    try {
      final created = await MockStore.instance.createUser(
        email: email,
        password: password,
        fullName: fullName,
        username: username,
      );
      _user = created;
      _isDemoSession = true;
      notifyListeners();
      return (error: null, user: created, needsEmailConfirmation: false);
    } catch (e) {
      return (
        error: e.toString().replaceFirst('Exception: ', ''),
        user: null,
        needsEmailConfirmation: false,
      );
    }
  }

  Future<String?> resetPasswordForEmail(String email) async {
    final client = SupabaseService.client;
    if (client != null) {
      try {
        await client.auth.resetPasswordForEmail(email.trim());
        return null;
      } on AuthException catch (e) {
        return e.message;
      } catch (_) {
        return 'Failed to send reset link.';
      }
    }
    await Future.delayed(const Duration(seconds: 1));
    return null;
  }

  Future<void> refreshUser() async {
    if (_user == null) return;
    final supaUser = SupabaseService.client?.auth.currentUser;
    if (!_isDemoSession && supaUser != null && supaUser.id == _user!.id) {
      _user = await SupabaseService.fetchProfile(supaUser);
      notifyListeners();
      return;
    }
    final fresh = await MockStore.instance.getUser(_user!.id);
    if (fresh != null) {
      _user = fresh;
      notifyListeners();
    }
  }

  Future<String?> updatePassword(String newPassword) async {
    if (_user == null) return 'Not signed in';
    final client = SupabaseService.client;
    if (!_isDemoSession && client != null && client.auth.currentUser != null) {
      try {
        await client.auth.updateUser(UserAttributes(password: newPassword));
        _passwordRecoveryPending = false;
        notifyListeners();
        return null;
      } on AuthException catch (e) {
        return e.message;
      } catch (e) {
        return e.toString();
      }
    }
    await MockStore.instance.ensureInitialized();
    MockStore.instance.passwords[_user!.id] = newPassword;
    return null;
  }

  Future<void> signOut() async {
    if (_user?.role == UserRole.assistant && _isDemoSession) {
      await MockStore.instance.setAvailability(_user!.id, 'offline');
    }
    final client = SupabaseService.client;
    if (client != null && client.auth.currentUser != null) {
      await client.auth.signOut();
    }
    _user = null;
    _isDemoSession = false;
    _passwordRecoveryPending = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }
}
