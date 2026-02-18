import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/api_client.dart';
import '../models/transaction.dart';

class TransactionListState {
  final bool isLoading;
  final List<Transaction> items;
  final int total;
  final int page;
  final String? error;

  const TransactionListState({
    this.isLoading = false,
    this.items = const [],
    this.total = 0,
    this.page = 1,
    this.error,
  });

  TransactionListState copyWith({
    bool? isLoading,
    List<Transaction>? items,
    int? total,
    int? page,
    String? error,
  }) {
    return TransactionListState(
      isLoading: isLoading ?? this.isLoading,
      items: items ?? this.items,
      total: total ?? this.total,
      page: page ?? this.page,
      error: error,
    );
  }

  bool get hasMore => items.length < total;
}

class TransactionNotifier extends StateNotifier<TransactionListState> {
  TransactionNotifier() : super(const TransactionListState());

  final _dio = ApiClient.instance.dio;

  Future<void> fetchHistory({int page = 1, String status = 'all'}) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final response = await _dio.get('/transactions', queryParameters: {
        'page': page,
        'per_page': 20,
        'status': status,
      });

      final data = response.data as Map<String, dynamic>;
      final items = (data['items'] as List)
          .map((e) => Transaction.fromJson(e as Map<String, dynamic>))
          .toList();

      if (page == 1) {
        state = TransactionListState(
          items: items,
          total: data['total'] as int,
          page: page,
        );
      } else {
        state = state.copyWith(
          items: [...state.items, ...items],
          total: data['total'] as int,
          page: page,
          isLoading: false,
        );
      }
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: getErrorMessage(e),
      );
    }
  }

  Future<void> loadMore({String status = 'all'}) async {
    if (state.isLoading || !state.hasMore) return;
    await fetchHistory(page: state.page + 1, status: status);
  }

  Future<Transaction?> fetchDetail(String id) async {
    try {
      final response = await _dio.get('/transactions/$id/status');
      // The status endpoint returns minimal data, find from list or construct
      final data = response.data as Map<String, dynamic>;
      // Try to find the full transaction from our cached list
      final cached = state.items.where((t) => t.id == id).toList();
      if (cached.isNotEmpty) return cached.first;
      return null;
    } catch (e) {
      return null;
    }
  }
}

final transactionProvider =
    StateNotifierProvider<TransactionNotifier, TransactionListState>((ref) {
  return TransactionNotifier();
});
