class AppException implements Exception {
  final String message;
  final int? statusCode;

  AppException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class AuthException extends AppException {
  AuthException(super.message, {super.statusCode});
}

class NetworkException extends AppException {
  NetworkException([String message = 'Connection failed. Please check your internet connection.'])
      : super(message);
}

class PaymentException extends AppException {
  PaymentException(super.message, {super.statusCode});
}
