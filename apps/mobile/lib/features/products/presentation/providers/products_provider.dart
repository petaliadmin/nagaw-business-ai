import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/products_repository.dart';
import '../../domain/models/product_model.dart';

final productsRepositoryProvider =
    Provider<ProductsRepository>((ref) => ProductsRepository());

class ProductsState {
  final List<ProductModel> products;
  final bool isLoading;
  final String? searchQuery;
  final String? error;

  const ProductsState({
    this.products = const [],
    this.isLoading = false,
    this.searchQuery,
    this.error,
  });

  List<ProductModel> get filtered {
    final q = (searchQuery ?? '').trim().toLowerCase();
    if (q.isEmpty) return products;
    final scored = <_Scored>[];
    for (final p in products) {
      final name = p.name.toLowerCase();
      int score = 0;
      if (name == q) {
        score = 1000;
      } else if (name.startsWith(q)) {
        score = 500;
      } else if (name.contains(q)) {
        score = 250;
      } else {
        // token overlap
        final tokens = q.split(RegExp(r'\s+'));
        for (final t in tokens) {
          if (t.isEmpty) continue;
          if (name.contains(t)) score += 50;
        }
      }
      if (score > 0) scored.add(_Scored(p, score));
    }
    scored.sort((a, b) => b.score.compareTo(a.score));
    return scored.map((s) => s.product).toList();
  }

  ProductsState copyWith({
    List<ProductModel>? products,
    bool? isLoading,
    String? searchQuery,
    String? error,
  }) {
    return ProductsState(
      products: products ?? this.products,
      isLoading: isLoading ?? this.isLoading,
      searchQuery: searchQuery ?? this.searchQuery,
      error: error,
    );
  }
}

class _Scored {
  final ProductModel product;
  final int score;
  _Scored(this.product, this.score);
}

class ProductsNotifier extends StateNotifier<ProductsState> {
  final ProductsRepository _repository;

  ProductsNotifier(this._repository) : super(const ProductsState()) {
    load();
  }

  Future<void> load() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final products = await _repository.getAll();
      state = state.copyWith(products: products, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void setSearch(String? query) {
    state = state.copyWith(searchQuery: query);
  }

  Future<ProductModel?> create(ProductModel draft) async {
    try {
      final created = await _repository.create(draft);
      state = state.copyWith(products: [created, ...state.products]);
      return created;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return null;
    }
  }

  Future<ProductModel?> update(String id, Map<String, dynamic> changes) async {
    try {
      final updated = await _repository.update(id, changes);
      state = state.copyWith(
        products: [
          for (final p in state.products) p.id == id ? updated : p,
        ],
      );
      return updated;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return null;
    }
  }

  Future<bool> delete(String id) async {
    try {
      await _repository.delete(id);
      state = state.copyWith(
        products: state.products.where((p) => p.id != id).toList(),
      );
      return true;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return false;
    }
  }
}

final productsProvider =
    StateNotifierProvider<ProductsNotifier, ProductsState>((ref) {
  return ProductsNotifier(ref.read(productsRepositoryProvider));
});
