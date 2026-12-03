import 'package:flutter_riverpod/legacy.dart';
import '../models/product.dart';

class CartState {
  final Map<int, Product> products;
  final Map<int, int> quantities;
  const CartState({this.products = const {}, this.quantities = const {}});
  int get itemCount => quantities.values.fold(0, (sum, value) => sum + value);
  double get total => quantities.entries.fold(
    0,
    (sum, entry) => sum + (products[entry.key]!.price * entry.value),
  );
}

class CartNotifier extends StateNotifier<CartState> {
  CartNotifier() : super(const CartState());
  void add(Product product) {
    if (product.quantity <= (state.quantities[product.id] ?? 0)) return;
    state = CartState(
      products: {...state.products, product.id: product},
      quantities: {
        ...state.quantities,
        product.id: (state.quantities[product.id] ?? 0) + 1,
      },
    );
  }

  void decrement(int id) {
    final count = state.quantities[id] ?? 0;
    if (count <= 1) {
      remove(id);
      return;
    }
    state = CartState(
      products: state.products,
      quantities: {...state.quantities, id: count - 1},
    );
  }

  void remove(int id) {
    final products = {...state.products}..remove(id);
    final quantities = {...state.quantities}..remove(id);
    state = CartState(products: products, quantities: quantities);
  }

  void clear() => state = const CartState();
}

final cartProvider = StateNotifierProvider<CartNotifier, CartState>(
  (ref) => CartNotifier(),
);
