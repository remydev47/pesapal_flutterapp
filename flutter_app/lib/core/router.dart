import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/secure_storage.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/register_screen.dart';
import '../features/home/home_screen.dart';
import '../features/payment/pay_now_screen.dart';
import '../features/payment/pesapal_webview_screen.dart';
import '../features/payment/payment_success_screen.dart';
import '../features/history/transaction_history_screen.dart';
import '../features/history/transaction_detail_screen.dart';
import '../features/receipt/receipt_screen.dart';
import '../features/qr/qr_generate_screen.dart';
import '../features/qr/qr_scan_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/login',
    redirect: (context, state) async {
      final isLoggedIn = await SecureStorage.isLoggedIn();
      final isAuthRoute = state.matchedLocation == '/login' ||
          state.matchedLocation == '/register';

      if (!isLoggedIn && !isAuthRoute) return '/login';
      if (isLoggedIn && isAuthRoute) return '/home';
      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/home',
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: '/pay',
        builder: (context, state) => const PayNowScreen(),
      ),
      GoRoute(
        path: '/pay/webview',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>? ?? {};
          return PesapalWebViewScreen(
            url: extra['url'] as String? ?? '',
            transactionId: extra['transactionId'] as String? ?? '',
          );
        },
      ),
      GoRoute(
        path: '/pay/success',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>? ?? {};
          return PaymentSuccessScreen(
            transactionId: extra['transactionId'] as String? ?? '',
          );
        },
      ),
      GoRoute(
        path: '/history',
        builder: (context, state) => const TransactionHistoryScreen(),
      ),
      GoRoute(
        path: '/history/:id',
        builder: (context, state) => TransactionDetailScreen(
          transactionId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: '/receipt/:id',
        builder: (context, state) => ReceiptScreen(
          transactionId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: '/qr/generate',
        builder: (context, state) => const QrGenerateScreen(),
      ),
      GoRoute(
        path: '/qr/scan',
        builder: (context, state) => const QrScanScreen(),
      ),
    ],
  );
});
