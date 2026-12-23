import 'package:flutter/foundation.dart';

import 'package:gifts_and_more/models/models.dart';

class CartProvider extends ChangeNotifier {
  final List<CartItem> _items = [];

  List<CartItem> get items => List.unmodifiable(_items);

  int get cartCount => _items.fold(0, (sum, item) => sum + item.quantity);

  double get cartTotal =>
      _items.fold(0.0, (sum, item) => sum + (item.price * item.quantity));

  void addToCart(CartItem newItem) {
    final idx = _items.indexWhere(
      (i) =>
          i.productId == newItem.productId &&
          i.color == newItem.color &&
          i.size == newItem.size,
    );
    if (idx != -1) {
      _items[idx] =
          _items[idx].copyWith(quantity: _items[idx].quantity + newItem.quantity);
    } else {
      _items.add(newItem);
    }
    notifyListeners();
  }

  void decrementQuantity(CartItem target) {
    final idx = _items.indexWhere(
      (i) =>
          i.productId == target.productId &&
          i.color == target.color &&
          i.size == target.size,
    );
    if (idx == -1) return;
    if (_items[idx].quantity <= 1) {
      _items.removeAt(idx);
    } else {
      _items[idx] = _items[idx].copyWith(quantity: _items[idx].quantity - 1);
    }
    notifyListeners();
  }

  void removeFromCart(String productId, {String? color, String? size}) {
    _items.removeWhere(
      (i) =>
          i.productId == productId &&
          (color == null || i.color == color) &&
          (size == null || i.size == size),
    );
    notifyListeners();
  }

  void clearCart() {
    _items.clear();
    notifyListeners();
  }
}
