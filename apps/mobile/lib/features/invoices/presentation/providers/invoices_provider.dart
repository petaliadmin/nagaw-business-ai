import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/invoices_repository.dart';
import '../../domain/models/invoice_model.dart';

final invoicesRepositoryProvider =
    Provider<InvoicesRepository>((ref) => InvoicesRepository());

class InvoicesState {
  final List<InvoiceModel> invoices;
  final bool isLoading;
  final bool isLoadingMore;
  final int page;
  final int totalPages;
  final String? statusFilter;
  final String? searchQuery;
  final String? error;

  const InvoicesState({
    this.invoices = const [],
    this.isLoading = false,
    this.isLoadingMore = false,
    this.page = 1,
    this.totalPages = 1,
    this.statusFilter,
    this.searchQuery,
    this.error,
  });

  bool get hasMore => page < totalPages;

  InvoicesState copyWith({
    List<InvoiceModel>? invoices,
    bool? isLoading,
    bool? isLoadingMore,
    int? page,
    int? totalPages,
    String? statusFilter,
    String? searchQuery,
    String? error,
  }) {
    return InvoicesState(
      invoices: invoices ?? this.invoices,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      page: page ?? this.page,
      totalPages: totalPages ?? this.totalPages,
      statusFilter: statusFilter ?? this.statusFilter,
      searchQuery: searchQuery ?? this.searchQuery,
      error: error,
    );
  }
}

class InvoicesNotifier extends StateNotifier<InvoicesState> {
  final InvoicesRepository _repository;

  InvoicesNotifier(this._repository) : super(const InvoicesState()) {
    load();
  }

  Future<void> load() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final result = await _repository.getAll(
        status: state.statusFilter,
        search: state.searchQuery,
      );
      state = state.copyWith(
        invoices: result.invoices,
        isLoading: false,
        page: result.page,
        totalPages: result.totalPages,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> loadMore() async {
    if (!state.hasMore || state.isLoadingMore) return;
    state = state.copyWith(isLoadingMore: true);
    try {
      final result = await _repository.getAll(
        page: state.page + 1,
        status: state.statusFilter,
        search: state.searchQuery,
      );
      state = state.copyWith(
        invoices: [...state.invoices, ...result.invoices],
        isLoadingMore: false,
        page: result.page,
        totalPages: result.totalPages,
      );
    } catch (e) {
      state = state.copyWith(isLoadingMore: false);
    }
  }

  void setStatusFilter(String? status) {
    state = state.copyWith(statusFilter: status, page: 1);
    load();
  }

  void setSearch(String? query) {
    state = state.copyWith(searchQuery: query, page: 1);
    load();
  }

  Future<void> markPaid(String id) async {
    final updated = await _repository.markPaid(id);
    state = state.copyWith(
      invoices: state.invoices
          .map((inv) => inv.id == id ? updated : inv)
          .toList(),
    );
  }
}

final invoicesProvider =
    StateNotifierProvider<InvoicesNotifier, InvoicesState>((ref) {
  return InvoicesNotifier(ref.read(invoicesRepositoryProvider));
});

final invoiceDetailProvider =
    FutureProvider.family<InvoiceModel, String>((ref, id) {
  return ref.read(invoicesRepositoryProvider).getById(id);
});
