import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gifts_and_more/data/catalog_data.dart';
import 'package:gifts_and_more/main.dart';
import 'package:gifts_and_more/models/models.dart';
import 'package:gifts_and_more/providers/auth_provider.dart';
import 'package:gifts_and_more/providers/cart_provider.dart';
import 'package:gifts_and_more/providers/theme_provider.dart';
import 'package:gifts_and_more/services/mock_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Unauthenticated app redirects to Sign In screen',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => ThemeProvider()),
          ChangeNotifierProvider(create: (_) => AuthProvider()),
          ChangeNotifierProvider(create: (_) => CartProvider()),
        ],
        child: const GiftsAndMoreApp(),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Gifts & More'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
    expect(find.text('Log In'), findsOneWidget);
  });

  test('CatalogData generates 336 products across 8 categories', () {
    expect(CatalogData.categories.length, 8);
    expect(CatalogData.allProducts.length, 336);
  });

  test('CartProvider adds, decrements, removes, and totals items', () {
    final cart = CartProvider();
    cart.addToCart(const CartItem(
      productId: 'p1',
      name: 'Rose Box',
      price: 10000,
      quantity: 2,
      color: 'Red',
      size: 'M',
    ));
    expect(cart.cartCount, 2);
    expect(cart.cartTotal, 20000);

    cart.decrementQuantity(cart.items.first);
    expect(cart.cartCount, 1);
    expect(cart.cartTotal, 10000);

    cart.removeFromCart('p1', color: 'Red', size: 'M');
    expect(cart.cartCount, 0);
  });

  test('MockStore verifies default admin and assistant credentials', () async {
    final admin = await MockStore.instance.verifyCredentials('user@admin.com', 'Admin');
    final assistant = await MockStore.instance.verifyCredentials('sarah@assistant.com', 'pass123');
    final invalid = await MockStore.instance.verifyCredentials('user@admin.com', 'wrong');

    expect(admin?.role, UserRole.admin);
    expect(assistant?.role, UserRole.assistant);
    expect(invalid, isNull);
  });
}
