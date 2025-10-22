class AppConfig {
  // Base URL for API calls
  static const String baseUrl = 'http://192.168.1.83:8000/api';

  // You can change this URL based on your environment
  // For production: 'https://yourdomain.com/api'
  // For local development: 'http://web-app.linkpc.net/:8000/api'
  // For localhost: 'http://localhost:8000/api'

  // WebSocket URL (usually same as base URL but with ws:// or wss://)
  static const String websocketUrl = 'ws://192.168.1.83:8000/ws';

  // Image base URL for displaying images
  static const String imageBaseUrl = 'http://192.168.1.83:8000/';

  // API timeout duration in seconds
  static const int apiTimeoutSeconds = 30;

  // WebSocket reconnect interval in seconds
  static const int websocketReconnectIntervalSeconds = 5;

  // Maximum retry attempts for failed requests
  static const int maxRetryAttempts = 3;
}
