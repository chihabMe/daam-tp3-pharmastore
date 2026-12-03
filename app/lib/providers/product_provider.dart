import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../models/product.dart';
import '../services/api_service.dart';
import 'auth_provider.dart';

class ProductState {
  final List<Product> products;
  final bool isLoading;
  final bool isMutating;
  final String? errorMessage;
  final String searchQuery;

  const ProductState({
    this.products = const [],
    this.isLoading = false,
    this.isMutating = false,
    this.errorMessage,
    this.searchQuery = '',
  });

  List<Product> get filteredProducts {
    if (searchQuery.trim().isEmpty) return products;
    final q = searchQuery.toLowerCase().trim();
    return products.where((p) {
      return p.name.toLowerCase().contains(q) ||
          p.description.toLowerCase().contains(q);
    }).toList();
  }

  int get totalStockCount => products.fold(0, (sum, p) => sum + p.quantity);
  int get lowStockCount => products.where((p) => p.isLowStock).length;
  int get outOfStockCount => products.where((p) => p.isOutOfStock).length;
  double get totalInventoryValue =>
      products.fold(0.0, (sum, p) => sum + (p.price * p.quantity));

  ProductState copyWith({
    List<Product>? products,
    bool? isLoading,
    bool? isMutating,
    String? errorMessage,
    String? searchQuery,
    bool clearError = false,
  }) {
    return ProductState(
      products: products ?? this.products,
      isLoading: isLoading ?? this.isLoading,
      isMutating: isMutating ?? this.isMutating,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      searchQuery: searchQuery ?? this.searchQuery,
    );
  }
}

class ProductNotifier extends StateNotifier<ProductState> {
  final ApiService _apiService;
  final Ref _ref;

  ProductNotifier(this._apiService, this._ref) : super(const ProductState()) {
    fetchProducts();
  }

  String? _getUserToken() {
    return _ref.read(authProvider).user?.token;
  }

  /// Exercise 02: Retrieve products from REST API
  Future<void> fetchProducts() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final token = _getUserToken();
      final products = await _apiService.getProducts(token: token);
      state = state.copyWith(
        products: products,
        isLoading: false,
        clearError: true,
      );
    } on ApiException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to fetch products: $e',
      );
    }
  }

  /// Exercise 02: Add new pharmaceutical product
  Future<bool> addProduct({
    required String name,
    required String description,
    required double price,
    required int quantity,
  }) async {
    state = state.copyWith(isMutating: true, clearError: true);
    try {
      final token = _getUserToken();
      final newProduct = await _apiService.addProduct(
        name: name,
        description: description,
        price: price,
        quantity: quantity,
        token: token,
      );
      state = state.copyWith(
        products: [newProduct, ...state.products],
        isMutating: false,
        clearError: true,
      );
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(isMutating: false, errorMessage: e.message);
      return false;
    } catch (e) {
      state = state.copyWith(
        isMutating: false,
        errorMessage: 'Error creating product: $e',
      );
      return false;
    }
  }

  /// Exercise 02: Edit / Update existing pharmaceutical product
  Future<bool> updateProduct({
    required int id,
    required String name,
    required String description,
    required double price,
    required int quantity,
  }) async {
    state = state.copyWith(isMutating: true, clearError: true);
    try {
      final token = _getUserToken();
      final updatedProduct = await _apiService.updateProduct(
        id: id,
        name: name,
        description: description,
        price: price,
        quantity: quantity,
        token: token,
      );

      final updatedList = state.products.map((p) {
        return p.id == id ? updatedProduct : p;
      }).toList();

      state = state.copyWith(
        products: updatedList,
        isMutating: false,
        clearError: true,
      );
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(isMutating: false, errorMessage: e.message);
      return false;
    } catch (e) {
      state = state.copyWith(
        isMutating: false,
        errorMessage: 'Error updating product: $e',
      );
      return false;
    }
  }

  /// Exercise 02: Delete product
  Future<bool> deleteProduct(int id) async {
    state = state.copyWith(isMutating: true, clearError: true);
    try {
      final token = _getUserToken();
      final success = await _apiService.deleteProduct(id: id, token: token);
      if (success) {
        final filtered = state.products.where((p) => p.id != id).toList();
        state = state.copyWith(
          products: filtered,
          isMutating: false,
          clearError: true,
        );
        return true;
      }
      return false;
    } on ApiException catch (e) {
      state = state.copyWith(isMutating: false, errorMessage: e.message);
      return false;
    } catch (e) {
      state = state.copyWith(
        isMutating: false,
        errorMessage: 'Error deleting product: $e',
      );
      return false;
    }
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }
}

final productListProvider =
    StateNotifierProvider<ProductNotifier, ProductState>((ref) {
      final apiService = ref.watch(apiServiceProvider);
      return ProductNotifier(apiService, ref);
    });
