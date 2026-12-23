import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:gifts_and_more/models/models.dart';
import 'package:gifts_and_more/providers/auth_provider.dart';
import 'package:gifts_and_more/screens/admin/admin_banners_screen.dart';
import 'package:gifts_and_more/screens/admin/admin_create_assistant_screen.dart';
import 'package:gifts_and_more/screens/admin/admin_dashboard_screen.dart';
import 'package:gifts_and_more/screens/admin/admin_login_screen.dart';
import 'package:gifts_and_more/screens/admin/admin_order_detail_screen.dart';
import 'package:gifts_and_more/screens/admin/admin_orders_screen.dart';
import 'package:gifts_and_more/screens/admin/admin_products_screen.dart';
import 'package:gifts_and_more/screens/admin/admin_profile_screen.dart';
import 'package:gifts_and_more/screens/admin/admin_request_detail_screen.dart';
import 'package:gifts_and_more/screens/admin/admin_requests_screen.dart';
import 'package:gifts_and_more/screens/admin/admin_shell.dart';
import 'package:gifts_and_more/screens/admin/admin_support_detail_screen.dart';
import 'package:gifts_and_more/screens/admin/admin_support_screen.dart';
import 'package:gifts_and_more/screens/admin/admin_user_detail_screen.dart';
import 'package:gifts_and_more/screens/admin/admin_users_screen.dart';
import 'package:gifts_and_more/screens/assistant/assistant_banners_screen.dart';
import 'package:gifts_and_more/screens/assistant/assistant_chat_detail_screen.dart';
import 'package:gifts_and_more/screens/assistant/assistant_dashboard_screen.dart';
import 'package:gifts_and_more/screens/assistant/assistant_live_agent_screen.dart';
import 'package:gifts_and_more/screens/assistant/assistant_login_screen.dart';
import 'package:gifts_and_more/screens/assistant/assistant_order_detail_screen.dart';
import 'package:gifts_and_more/screens/assistant/assistant_orders_screen.dart';
import 'package:gifts_and_more/screens/assistant/assistant_products_screen.dart';
import 'package:gifts_and_more/screens/assistant/assistant_profile_screen.dart';
import 'package:gifts_and_more/screens/assistant/assistant_request_detail_screen.dart';
import 'package:gifts_and_more/screens/assistant/assistant_requests_screen.dart';
import 'package:gifts_and_more/screens/assistant/assistant_shell.dart';
import 'package:gifts_and_more/screens/auth/forgot_password_screen.dart';
import 'package:gifts_and_more/screens/auth/login_screen.dart';
import 'package:gifts_and_more/screens/auth/signup_screen.dart';
import 'package:gifts_and_more/screens/customer/chat_list_screen.dart';
import 'package:gifts_and_more/screens/customer/chat_room_screen.dart';
import 'package:gifts_and_more/screens/customer/checkout_screen.dart';
import 'package:gifts_and_more/screens/customer/custom_request_screen.dart';
import 'package:gifts_and_more/screens/customer/customer_shell.dart';
import 'package:gifts_and_more/screens/customer/gift_finder_screens.dart';
import 'package:gifts_and_more/screens/customer/gift_screen.dart';
import 'package:gifts_and_more/screens/customer/home_screen.dart';
import 'package:gifts_and_more/screens/customer/notifications_screen.dart';
import 'package:gifts_and_more/screens/customer/order_detail_screen.dart';
import 'package:gifts_and_more/screens/customer/orders_screen.dart';
import 'package:gifts_and_more/screens/customer/package_details_screen.dart';
import 'package:gifts_and_more/screens/customer/payment_screen.dart';
import 'package:gifts_and_more/screens/customer/personal_info_screen.dart';
import 'package:gifts_and_more/screens/customer/product_details_screen.dart';
import 'package:gifts_and_more/screens/customer/profile_screen.dart';
import 'package:gifts_and_more/screens/customer/security_settings_screen.dart';
import 'package:gifts_and_more/screens/customer/send_gift_screen.dart';
import 'package:gifts_and_more/screens/customer/simple_product_screen.dart';
import 'package:gifts_and_more/screens/shared/banner_form_screen.dart';
import 'package:gifts_and_more/screens/shared/product_form_screen.dart';

GoRouter buildAppRouter(AuthProvider auth) {
  return GoRouter(
    initialLocation: '/',
    refreshListenable: auth,
    redirect: (BuildContext context, GoRouterState state) {
      if (auth.loading) return null;
      final loc = state.matchedLocation;

      final isPublicAuth = loc.startsWith('/auth/') ||
          loc == '/admin-portal/login' ||
          loc == '/assistant-portal/login';

      if (auth.passwordRecoveryPending && loc != '/profile/security') {
        return '/profile/security';
      }

      if (!auth.isAuthenticated) {
        return isPublicAuth ? null : '/auth/login';
      }

      if (isPublicAuth) {
        if (auth.role == UserRole.admin) return '/admin-portal';
        if (auth.role == UserRole.assistant) return '/assistant/dashboard';
        return '/';
      }

      if (loc.startsWith('/assistant/') && auth.role != UserRole.assistant) {
        if (auth.role == UserRole.admin) return '/admin-portal';
        return '/';
      }

      if (loc.startsWith('/admin-portal') &&
          loc != '/admin-portal/login' &&
          auth.role != UserRole.admin) {
        if (auth.role == UserRole.assistant) return '/assistant/dashboard';
        return '/';
      }

      return null;
    },
    routes: [
      // Auth
      GoRoute(
        path: '/auth/login',
        builder: (_, _) => const LoginScreen(),
      ),
      GoRoute(
        path: '/auth/signup',
        builder: (_, _) => const SignupScreen(),
      ),
      GoRoute(
        path: '/auth/forgot-password',
        builder: (_, _) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/assistant-portal/login',
        builder: (_, _) => const AssistantLoginScreen(),
      ),
      GoRoute(
        path: '/admin-portal/login',
        builder: (_, _) => const AdminLoginScreen(),
      ),

      // Customer 4-Tab Shell
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => CustomerShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/',
                builder: (_, _) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/gift',
                builder: (_, state) => GiftScreen(
                  initialCategory: state.uri.queryParameters['category'],
                  initialQuery: state.uri.queryParameters['q'],
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/orders',
                builder: (_, _) => const OrdersScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (_, _) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),

      // Customer Secondary Routes
      GoRoute(
        path: '/notifications',
        builder: (_, _) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/package-details',
        builder: (_, state) => PackageDetailsScreen(
          id: state.uri.queryParameters['id'],
          title: state.uri.queryParameters['title'],
        ),
      ),
      GoRoute(
        path: '/product-details',
        builder: (_, state) => ProductDetailsScreen(
          id: state.uri.queryParameters['id'] ?? '',
        ),
      ),
      GoRoute(
        path: '/product/:id',
        builder: (_, state) => SimpleProductScreen(
          id: state.pathParameters['id'] ?? '',
        ),
      ),
      GoRoute(
        path: '/orders/:id',
        builder: (_, state) => OrderDetailScreen(
          id: state.pathParameters['id'] ?? '',
        ),
      ),
      GoRoute(
        path: '/checkout',
        builder: (_, _) => const CheckoutScreen(),
      ),
      GoRoute(
        path: '/checkout/send-gift',
        builder: (_, state) => SendGiftScreen(
          productId: state.uri.queryParameters['productId'],
        ),
      ),
      GoRoute(
        path: '/checkout/payment',
        builder: (_, state) => PaymentScreen(
          orderId: state.uri.queryParameters['orderId'] ?? 'ORD-DEMO',
          amount:
              double.tryParse(state.uri.queryParameters['amount'] ?? '') ?? 0,
        ),
      ),
      GoRoute(
        path: '/chat',
        builder: (_, _) => const ChatListScreen(),
      ),
      GoRoute(
        path: '/chat/room',
        builder: (_, state) => ChatRoomScreen(
          conversationId: state.uri.queryParameters['conversationId'],
          orderId: state.uri.queryParameters['orderId'],
        ),
      ),
      GoRoute(
        path: '/custom-request',
        builder: (_, _) => const CustomRequestScreen(),
      ),
      GoRoute(
        path: '/gift-finder',
        builder: (_, _) => const GiftFinderRecipientScreen(),
      ),
      GoRoute(
        path: '/gift-finder/purpose',
        builder: (_, state) => GiftFinderPurposeScreen(
          sex: state.uri.queryParameters['sex'],
        ),
      ),
      GoRoute(
        path: '/gift-finder/budget',
        builder: (_, state) => GiftFinderBudgetScreen(
          sex: state.uri.queryParameters['sex'],
          purpose: state.uri.queryParameters['purpose'],
        ),
      ),
      GoRoute(
        path: '/gift-finder/suggestions',
        builder: (_, state) => GiftFinderSuggestionsScreen(
          sex: state.uri.queryParameters['sex'],
          purpose: state.uri.queryParameters['purpose'],
          budget: state.uri.queryParameters['budget'],
        ),
      ),
      GoRoute(
        path: '/profile/personal-info',
        builder: (_, _) => const PersonalInfoScreen(),
      ),
      GoRoute(
        path: '/profile/security',
        builder: (_, _) => const SecuritySettingsScreen(),
      ),

      // Assistant Portal 6-Tab Shell
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AssistantShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/assistant/dashboard',
                builder: (_, _) => const AssistantDashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/assistant/live-agent',
                builder: (_, _) => const AssistantLiveAgentScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/assistant/orders',
                builder: (_, _) => const AssistantOrdersScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/assistant/products',
                builder: (_, _) => const AssistantProductsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/assistant/banners',
                builder: (_, _) => const AssistantBannersScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/assistant/requests',
                builder: (_, _) => const AssistantRequestsScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/assistant/profile',
        builder: (_, _) => const AssistantProfileScreen(),
      ),
      GoRoute(
        path: '/assistant/live-agent/:id',
        builder: (_, state) => AssistantChatDetailScreen(
          id: state.pathParameters['id'] ?? '',
        ),
      ),
      GoRoute(
        path: '/assistant/manage-orders/:id',
        builder: (_, state) => AssistantOrderDetailScreen(
          id: state.pathParameters['id'] ?? '',
        ),
      ),
      GoRoute(
        path: '/assistant/manage-products/new',
        builder: (_, _) => const ProductFormScreen(),
      ),
      GoRoute(
        path: '/assistant/manage-products/:id',
        builder: (_, state) => ProductFormScreen(
          productId: state.pathParameters['id'],
        ),
      ),
      GoRoute(
        path: '/assistant/manage-banners/new',
        builder: (_, _) => const BannerFormScreen(),
      ),
      GoRoute(
        path: '/assistant/manage-banners/:id',
        builder: (_, state) => BannerFormScreen(
          bannerId: state.pathParameters['id'],
        ),
      ),
      GoRoute(
        path: '/assistant/manage-requests/:id',
        builder: (_, state) => AssistantRequestDetailScreen(
          id: state.pathParameters['id'] ?? '',
        ),
      ),

      // Admin Portal 5-Tab Shell
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AdminShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin-portal',
                builder: (_, _) => const AdminDashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin-portal/orders',
                builder: (_, _) => const AdminOrdersScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin-portal/products',
                builder: (_, _) => const AdminProductsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin-portal/support',
                builder: (_, _) => const AdminSupportScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin-portal/users',
                builder: (_, _) => const AdminUsersScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/admin-portal/profile',
        builder: (_, _) => const AdminProfileScreen(),
      ),
      GoRoute(
        path: '/admin-portal/orders/:id',
        builder: (_, state) => AdminOrderDetailScreen(
          id: state.pathParameters['id'] ?? '',
        ),
      ),
      GoRoute(
        path: '/admin-portal/products/new',
        builder: (_, _) => const ProductFormScreen(),
      ),
      GoRoute(
        path: '/admin-portal/products/:id',
        builder: (_, state) => ProductFormScreen(
          productId: state.pathParameters['id'],
        ),
      ),
      GoRoute(
        path: '/admin-portal/banners',
        builder: (_, _) => const AdminBannersScreen(),
      ),
      GoRoute(
        path: '/admin-portal/banners/new',
        builder: (_, _) => const BannerFormScreen(),
      ),
      GoRoute(
        path: '/admin-portal/banners/:id',
        builder: (_, state) => BannerFormScreen(
          bannerId: state.pathParameters['id'],
        ),
      ),
      GoRoute(
        path: '/admin-portal/requests',
        builder: (_, _) => const AdminRequestsScreen(),
      ),
      GoRoute(
        path: '/admin-portal/requests/:id',
        builder: (_, state) => AdminRequestDetailScreen(
          id: state.pathParameters['id'] ?? '',
        ),
      ),
      GoRoute(
        path: '/admin-portal/support/:id',
        builder: (_, state) => AdminSupportDetailScreen(
          id: state.pathParameters['id'] ?? '',
        ),
      ),
      GoRoute(
        path: '/admin-portal/users/create-assistant',
        builder: (_, _) => const AdminCreateAssistantScreen(),
      ),
      GoRoute(
        path: '/admin-portal/users/:id',
        builder: (_, state) => AdminUserDetailScreen(
          id: state.pathParameters['id'] ?? '',
        ),
      ),
    ],
  );
}
