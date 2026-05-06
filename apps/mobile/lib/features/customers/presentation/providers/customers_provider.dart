import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/customers_repository.dart';
import '../../domain/models/customer_model.dart';

final customersRepositoryProvider =
    Provider<CustomersRepository>((ref) => CustomersRepository());

class CustomersState {
  final List<CustomerModel> customers;
  final bool isLoading;
  final String? searchQuery;
  final String? error;

  const CustomersState({
    this.customers = const [],
    this.isLoading = false,
    this.searchQuery,
    this.error,
  });

  List<CustomerModel> get filtered {
    if (searchQuery == null || searchQuery!.isEmpty) return customers;
    final q = searchQuery!.toLowerCase();
    return customers.where((c) =>
      c.name.toLowerCase().contains(q) ||
      (c.phone?.contains(q) ?? false)
    ).toList();
  }

  CustomersState copyWith({
    List<CustomerModel>? customers,
    bool? isLoading,
    String? searchQuery,
    String? error,
  }) {
    return CustomersState(
      customers: customers ?? this.customers,
      isLoading: isLoading ?? this.isLoading,
      searchQuery: searchQuery ?? this.searchQuery,
      error: error,
    );
  }
}

class CustomersNotifier extends StateNotifier<CustomersState> {
  final CustomersRepository _repository;

  CustomersNotifier(this._repository) : super(const CustomersState()) {
    load();
  }

  Future<void> load() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final customers = await _repository.getAll();
      state = state.copyWith(customers: customers, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void setSearch(String? query) {
    state = state.copyWith(searchQuery: query);
  }
}

final customersProvider =
    StateNotifierProvider<CustomersNotifier, CustomersState>((ref) {
  return CustomersNotifier(ref.read(customersRepositoryProvider));
});
