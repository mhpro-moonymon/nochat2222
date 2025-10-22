import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/user.dart';
import '../services/api_service.dart';
import '../services/connectivity_service.dart';

class AuthProvider with ChangeNotifier {
  final ApiService _apiService = ApiService.instance;
  final ConnectivityService _connectivityService = ConnectivityService();
  User? _currentUser;
  bool _isLoading = false;
  String? _error;
  bool _isOffline = false;

  AuthProvider() {
    _initializeAuth();
  }

  Future<void> _initializeAuth() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');

      if (token != null) {
        print(
          'AuthProvider: Loading token from storage: ${token.substring(0, 10)}...',
        );
        _apiService.setToken(token);

        // Try to get user data
        try {
          _currentUser = await _apiService.getCurrentUser();
          print('AuthProvider: User loaded successfully');
        } catch (e) {
          print('AuthProvider: Failed to load user: $e');
          // Load from local storage as fallback
          _currentUser = await _loadUserDataLocally();
        }
      } else {
        print('AuthProvider: No token found in storage');
      }
    } catch (e) {
      print('AuthProvider: Error during initialization: $e');
    }
  }

  User? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isAuthenticated => _currentUser != null;
  bool get isOffline => _isOffline;

  String? get token {
    // Get token from ApiService
    return _apiService.token;
  }

  // Save user data locally
  Future<void> _saveUserDataLocally(User user, String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', token);
    await prefs.setString('user_data', jsonEncode(user.toJson()));
    print('User data saved locally: ${user.name}');
  }

  // Load user data from local storage
  Future<User?> _loadUserDataLocally() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userDataString = prefs.getString('user_data');
      if (userDataString != null) {
        final userData = jsonDecode(userDataString);
        return User.fromJson(userData);
      }
    } catch (e) {
      print('Error loading user data locally: $e');
    }
    return null;
  }

  // Clear local user data
  Future<void> _clearUserDataLocally() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    await prefs.remove('user_data');
    print('Local user data cleared');
  }

  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');

      if (token != null) {
        print('Token retrieved from SharedPreferences: $token');
        _apiService.setToken(token);

        try {
          // Check internet connectivity first
          final hasInternet = await _connectivityService
              .hasInternetConnection();
          if (!hasInternet) {
            throw Exception('No internet connection');
          }

          // Try to get current user from server
          _currentUser = await _apiService.getCurrentUser();
          _isOffline = false;
          print('User data retrieved from server successfully');
        } catch (e) {
          print('Server connection failed, loading user data locally: $e');
          // If server connection fails, load user data from local storage
          _currentUser = await _loadUserDataLocally();
          _isOffline = true;
          _error =
              'لا يوجد اتصال بالإنترنت. تم تحميل البيانات المحفوظة محلياً.';
        }
      } else {
        print('No token found in SharedPreferences');
      }
    } catch (e) {
      _error = e.toString();
      print('Initialize error: $e');
      // Try to load user data locally as fallback
      _currentUser = await _loadUserDataLocally();
      if (_currentUser != null) {
        _isOffline = true;
        _error = 'لا يوجد اتصال بالإنترنت. تم تحميل البيانات المحفوظة محلياً.';
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _error = null;
    _isOffline = false;
    notifyListeners();

    try {
      final response = await _apiService.login(email, password);
      _currentUser = User.fromJson(response['data']['user']);

      // Save user data and token locally
      await _saveUserDataLocally(_currentUser!, response['data']['token']);

      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> register(String name, String email, String password) async {
    _isLoading = true;
    _error = null;
    _isOffline = false;
    notifyListeners();

    try {
      final response = await _apiService.register(name, email, password);
      _currentUser = User.fromJson(response['data']['user']);

      // Save user data and token locally
      await _saveUserDataLocally(_currentUser!, response['data']['token']);

      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> anonymousLogin() async {
    _isLoading = true;
    _error = null;
    _isOffline = false;
    notifyListeners();

    try {
      final response = await _apiService.anonymousLogin();
      _currentUser = User.fromJson(response['data']['user']);

      // Save user data and token locally
      await _saveUserDataLocally(_currentUser!, response['data']['token']);
      print('Token saved to SharedPreferences: ${response['data']['token']}');

      return true;
    } catch (e) {
      _error = e.toString();
      print('AuthProvider anonymous login error: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    try {
      await _apiService.logout();
    } catch (e) {
      // Ignore logout errors
    }

    _currentUser = null;
    _apiService.setToken('');
    _isOffline = false;

    // Clear all local data
    await _clearUserDataLocally();

    notifyListeners();
  }

  Future<bool> updateProfile(Map<String, dynamic> profileData) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _currentUser = await _apiService.updateProfile(profileData);
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void setCurrentUser(User user) {
    _currentUser = user;
    notifyListeners();
  }

  Future<bool> convertToRegularAccount(
    String name,
    String email,
    String password,
  ) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _currentUser = await _apiService.convertToRegularAccount(
        name,
        email,
        password,
      );
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  // Retry connection to server
  Future<bool> retryConnection() async {
    if (!_isOffline || _currentUser == null) return false;

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      // Check internet connectivity first
      final hasInternet = await _connectivityService.hasInternetConnection();
      if (!hasInternet) {
        throw Exception('No internet connection');
      }

      // Try to get current user from server
      final user = await _apiService.getCurrentUser();
      _currentUser = user;
      _isOffline = false;

      // Update local data with fresh server data
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      if (token != null) {
        await _saveUserDataLocally(_currentUser!, token);
      }

      print('Connection restored successfully');
      return true;
    } catch (e) {
      _error = 'فشل في الاتصال بالخادم. تأكد من اتصال الإنترنت.';
      print('Retry connection failed: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
