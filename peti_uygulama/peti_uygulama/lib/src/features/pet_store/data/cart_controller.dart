import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/product.dart';

class CartItem {
  final Product product;
  final int quantity;

  const CartItem({required this.product, required this.quantity});

  CartItem copyWith({Product? product, int? quantity}) {
    return CartItem(
      product: product ?? this.product,
      quantity: quantity ?? this.quantity,
    );
  }
}

class CartController extends Notifier<List<CartItem>> {
  @override
  List<CartItem> build() {
    return [];
  }

  void addToCart(Product product) {
    state = [
      if (state.any((item) => item.product.id == product.id))
        for (final item in state)
          if (item.product.id == product.id)
            item.copyWith(quantity: item.quantity + 1)
          else
            item
      else
        ...state,
        CartItem(product: product, quantity: 1),
    ];
  }

  void removeFromCart(String productId) {
    state = state.where((item) => item.product.id != productId).toList();
  }
  
  void clearCart() {
    state = [];
  }

  double get totalPrice {
    return state.fold(0, (total, item) => total + (item.product.price * item.quantity));
  }
}

final cartProvider = NotifierProvider<CartController, List<CartItem>>(() {
  return CartController();
});

final cartTotalProvider = Provider<double>((ref) {
  final cart = ref.watch(cartProvider);
  return cart.fold(0, (total, item) => total + (item.product.price * item.quantity));
});
