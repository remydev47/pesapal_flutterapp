import 'package:dio/dio.dart';
import 'constants.dart';
import 'secure_storage.dart';
import 'exceptions.dart';

class ApiClient {
  static ApiClient? _instance;
  late final Dio _dio;

  ApiClient._() {
    _dio = Dio(BaseOptions(
      baseUrl: AppConstants.baseUrl,
      connectTimeout: Duration(seconds: AppConstants.connectTimeoutSeconds),
      receiveTimeout: Duration(seconds: AppConstants.receiveTimeoutSeconds),
      headers: {'Content-Type': 'application/json'},
    ));

    print('ApiClient initialized with baseUrl: ${AppConstants.baseUrl}');
    
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        print('REQUEST[${options.method}] => PATH: ${options.path} URL: ${options.uri}');
        final token = await SecureStorage.getAccessToken();
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        return handler.next(options);
      },
      onError: (error, handler) async {
        print('ERROR[${error.response?.statusCode}] => PATH: ${error.requestOptions.path}');
        if (error.response?.statusCode == 401) {
          try {
            final refreshed = await _refreshTokens();
            if (refreshed) {
              // Retry original request with new token
              final token = await SecureStorage.getAccessToken();
              error.requestOptions.headers['Authorization'] = 'Bearer $token';
              final retryResponse = await _dio.fetch(error.requestOptions);
              return handler.resolve(retryResponse);
            }
          } catch (_) {
            await SecureStorage.clearAll();
          }
        }
        return handler.next(error);
      },
    ));
  }

  static ApiClient get instance {
    _instance ??= ApiClient._();
    return _instance!;
  }

  Dio get dio => _dio;

  Future<bool> _refreshTokens() async {
    try {
      final refreshToken = await SecureStorage.getRefreshToken();
      if (refreshToken == null) return false;

      // Use a clean Dio instance to avoid interceptor loops
      final refreshDio = Dio(BaseOptions(
        baseUrl: AppConstants.baseUrl,
        headers: {'Content-Type': 'application/json'},
      ));

      final response = await refreshDio.post('/auth/refresh', data: {
        'refresh_token': refreshToken,
      });

      if (response.statusCode == 200) {
        await SecureStorage.saveTokens(
          accessToken: response.data['access_token'],
          refreshToken: response.data['refresh_token'],
        );
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }
}

/// Helper to extract user-friendly error messages from Dio errors
String getErrorMessage(dynamic error) {
  if (error is DioException) {
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout) {
      return 'Connection timed out. Please try again.';
    }
    if (error.type == DioExceptionType.connectionError) {
      return 'Connection failed. Please check your internet connection.';
    }
    final data = error.response?.data;
    if (data is Map && data.containsKey('detail')) {
      return data['detail'].toString();
    }
    return 'An unexpected error occurred.';
  }
  if (error is AppException) {
    return error.message;
  }
  return error.toString();
}
