import 'dart:io';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';

class ConnectivityService {
  static final ConnectivityService _instance = ConnectivityService._internal();
  factory ConnectivityService() => _instance;
  ConnectivityService._internal();

  // Check internet connectivity by trying to reach a reliable server
  Future<bool> hasInternetConnection() async {
    try {
      // Try to reach Google's DNS server
      final result = await InternetAddress.lookup('8.8.8.8');
      if (result.isNotEmpty && result[0].rawAddress.isNotEmpty) {
        return true;
      }
    } catch (e) {
      print('Internet connectivity check failed: $e');
    }

    // Fallback: try to make an HTTP request to a reliable endpoint
    try {
      final response = await http
          .get(Uri.parse('https://www.google.com'))
          .timeout(const Duration(seconds: 5));
      return response.statusCode == 200;
    } catch (e) {
      print('HTTP connectivity check failed: $e');
      return false;
    }
  }

  // Check if the app's backend server is reachable
  Future<bool> isBackendReachable() async {
    try {
      // Use the health check endpoint from API
      final response = await http
          .get(Uri.parse('${AppConfig.baseUrl}/health'))
          .timeout(const Duration(seconds: 5));
      return response.statusCode == 200;
    } catch (e) {
      print('Backend connectivity check failed: $e');
      return false;
    }
  }

  // Monitor connectivity changes
  Stream<bool> get connectivityStream async* {
    while (true) {
      yield await hasInternetConnection();
      await Future.delayed(const Duration(seconds: 10));
    }
  }
}
