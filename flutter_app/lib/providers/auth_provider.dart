import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/api_client.dart';
import '../core/secure_storage.dart';
import '../models/auth_token.dart';
import '../models/user.dart';

class AuthState {
  final bool isLoading;
  final bool isAuthenticated;
  final UserModel? user;
  final String? error;

  const AuthState({
    this.isLoading = false,
    this.isAuthenticated = false,
    this.user,
    this.error,
  });

  AuthState copyWith({
    bool? isLoading,
    bool? isAuthenticated,
    UserModel? user,
    String? error,
  }) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      user: user ?? this.user,
      error: error,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier() : super(const AuthState());

  final _dio = ApiClient.instance.dio;

  Future<void> checkAuthStatus() async {
    final isLoggedIn = await SecureStorage.isLoggedIn();
    if (isLoggedIn) {
      final email = await SecureStorage.getUserEmail();
      state = AuthState(
        isAuthenticated: true,
        user: email != null
            ? UserModel(id: '', email: email)
            : null,
      );
    }
  }

  Future<bool> login(String email, String password) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final response = await _dio.post('/auth/login', data: {
        'email': email,
        'password': password,
      });

      final authResponse = AuthResponse.fromJson(response.data);
      await SecureStorage.saveTokens(
        accessToken: authResponse.accessToken,
        refreshToken: authResponse.refreshToken,
      );
      await SecureStorage.saveUserEmail(authResponse.user.email);

      state = AuthState(
        isAuthenticated: true,
        user: authResponse.user,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: getErrorMessage(e),
      );
      return false;
    }
  }

  Future<bool> register(String email, String password, {String? phone}) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final data = <String, dynamic>{
        'email': email,
        'password': password,
      };
      if (phone != null && phone.isNotEmpty) data['phone'] = phone;

      final response = await _dio.post('/auth/register', data: data);

      final authResponse = AuthResponse.fromJson(response.data);
      await SecureStorage.saveTokens(
        accessToken: authResponse.accessToken,
        refreshToken: authResponse.refreshToken,
      );
      await SecureStorage.saveUserEmail(authResponse.user.email);

      state = AuthState(
        isAuthenticated: true,
        user: authResponse.user,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: getErrorMessage(e),
      );
      return false;
    }
  }

  Future<void> logout() async {
    try {
      final refreshToken = await SecureStorage.getRefreshToken();
      if (refreshToken != null) {
        await _dio.post('/auth/logout', data: {
          'refresh_token': refreshToken,
        });
      }
    } catch (_) {
      // Even if logout API fails, clear local state
    }
    await SecureStorage.clearAll();
    state = const AuthState();
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier();
});
