import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../core/api_client.dart';

class PaymentState {
  final bool isLoading;
  final String? transactionId;
  final String? redirectUrl;
  final String? status;
  final String? error;

  const PaymentState({
    this.isLoading = false,
    this.transactionId,
    this.redirectUrl,
    this.status,
    this.error,
  });

  PaymentState copyWith({
    bool? isLoading,
    String? transactionId,
    String? redirectUrl,
    String? status,
    String? error,
  }) {
    return PaymentState(
      isLoading: isLoading ?? this.isLoading,
      transactionId: transactionId ?? this.transactionId,
      redirectUrl: redirectUrl ?? this.redirectUrl,
      status: status ?? this.status,
      error: error,
    );
  }
}

class PaymentNotifier extends StateNotifier<PaymentState> {
  PaymentNotifier() : super(const PaymentState());

  final _dio = ApiClient.instance.dio;
  static const _uuid = Uuid();

  Future<Map<String, dynamic>> initiatePayment({
    required double amount,
    required String recipient,
    required String method,
    String? cardToken,
  }) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final idempotencyKey = _uuid.v4();

      final data = <String, dynamic>{
        'amount': amount,
        'recipient': recipient,
        'method': method,
        'idempotency_key': idempotencyKey,
      };
      // SECURITY: card data stays client-side — only token sent
      if (cardToken != null) data['card_token'] = cardToken;

      final response = await _dio.post('/payments/initiate', data: data);

      final result = response.data as Map<String, dynamic>;
      state = PaymentState(
        transactionId: result['transaction_id'],
        redirectUrl: result['redirect_url'],
        status: result['status'],
      );
      return result;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: getErrorMessage(e),
      );
      rethrow;
    }
  }

  Future<String> pollStatus(String transactionId) async {
    try {
      final response =
          await _dio.get('/transactions/$transactionId/status');
      final status = response.data['status'] as String;
      state = state.copyWith(status: status);
      return status;
    } catch (e) {
      return 'PENDING'; // Continue polling on network errors
    }
  }

  void reset() {
    state = const PaymentState();
  }
}

final paymentProvider =
    StateNotifierProvider<PaymentNotifier, PaymentState>((ref) {
  return PaymentNotifier();
});
