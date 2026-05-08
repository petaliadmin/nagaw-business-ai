import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/quotes_repository.dart';
import '../../domain/models/quote_model.dart';

final quotesRepositoryProvider =
    Provider<QuotesRepository>((ref) => QuotesRepository());

class QuotesState {
  final List<QuoteModel> quotes;
  final bool isLoading;
  final bool isLoadingMore;
  final int page;
  final int totalPages;
  final String? statusFilter;
  final String? searchQuery;
  final String? error;

  const QuotesState({
    this.quotes = const [],
    this.isLoading = false,
    this.isLoadingMore = false,
    this.page = 1,
    this.totalPages = 1,
    this.statusFilter,
    this.searchQuery,
    this.error,
  });

  bool get hasMore => page < totalPages;

  QuotesState copyWith({
    List<QuoteModel>? quotes,
    bool? isLoading,
    bool? isLoadingMore,
    int? page,
    int? totalPages,
    String? statusFilter,
    String? searchQuery,
    String? error,
  }) {
    return QuotesState(
      quotes: quotes ?? this.quotes,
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

class QuotesNotifier extends StateNotifier<QuotesState> {
  final QuotesRepository _repository;

  QuotesNotifier(this._repository) : super(const QuotesState()) {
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
        quotes: result.quotes,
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
        quotes: [...state.quotes, ...result.quotes],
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

  Future<void> accept(String id) async {
    final updated = await _repository.accept(id);
    state = state.copyWith(
      quotes: state.quotes.map((q) => q.id == id ? updated : q).toList(),
    );
  }

  Future<void> reject(String id) async {
    final updated = await _repository.reject(id);
    state = state.copyWith(
      quotes: state.quotes.map((q) => q.id == id ? updated : q).toList(),
    );
  }
}

final quotesProvider =
    StateNotifierProvider<QuotesNotifier, QuotesState>((ref) {
  return QuotesNotifier(ref.read(quotesRepositoryProvider));
});

final quoteDetailProvider =
    FutureProvider.family<QuoteModel, String>((ref, id) {
  return ref.read(quotesRepositoryProvider).getById(id);
});
