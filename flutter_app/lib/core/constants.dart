class AppConstants {
  static const String baseUrl = 'http://127.0.0.1:8000'; // iOS Simulator uses localhost
  // For Android Emulator: use 'http://10.0.2.2:8000'
  // For real device on same WiFi: use your machine's local IP
  // e.g. 'http://192.168.1.100:8000'

  static const int connectTimeoutSeconds = 10;
  static const int receiveTimeoutSeconds = 30;
  static const int pollingIntervalSeconds = 5;
  static const int maxPollingRetries = 12;

  static const String accessTokenKey = 'access_token';
  static const String refreshTokenKey = 'refresh_token';
  static const String userEmailKey = 'user_email';
}
