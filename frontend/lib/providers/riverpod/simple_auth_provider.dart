import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../../models/user.dart';
import '../../services/api_service.dart';

// Simple Auth State
@immutable
class SimpleAuthState {
  final User? user;
  final bool isLoading;
  final String? error;

  const SimpleAuthState({this.user, this.isLoading = false, this.error});

  SimpleAuthState copyWith({User? user, bool? isLoading, String? error}) {
    return SimpleAuthState(
      user: user,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }

  bool get isAuthenticated => user != null;
}

// Simple Auth Notifier
class SimpleAuthNotifier extends StateNotifier<SimpleAuthState> {
  final ApiService _apiService;
  SharedPreferences? _prefs;

  SimpleAuthNotifier(this._apiService, this._prefs)
    : super(const SimpleAuthState()) {
    _initializePrefs();
  }

  Future<void> _initializePrefs() async {
    _prefs = await SharedPreferences.getInstance();
    _loadUserFromStorage();
  }

  // Load user from storage on startup
  void _loadUserFromStorage() {
    if (_prefs == null) return;

    try {
      final userJson = _prefs!.getString('user_data');
      if (userJson != null) {
        final userMap = json.decode(userJson);
        final user = User.fromJson(userMap);
        final token = _prefs!.getString('auth_token');
        if (token != null) {
          _apiService.setToken(token);
          state = state.copyWith(user: user);
          print('SimpleAuth: User loaded from storage: ${user.name}');
        }
      }
    } catch (e) {
      print('SimpleAuth: Error loading user from storage: $e');
    }
  }

  // Save user to storage
  Future<void> _saveUserToStorage(User user, String token) async {
    if (_prefs == null) return;

    try {
      await _prefs!.setString('user_data', json.encode(user.toJson()));
      await _prefs!.setString('auth_token', token);
      _apiService.setToken(token);
      print('SimpleAuth: User saved to storage: ${user.name}');
    } catch (e) {
      print('SimpleAuth: Error saving user to storage: $e');
    }
  }

  // Clear user from storage
  Future<void> _clearUserFromStorage() async {
    if (_prefs == null) return;

    try {
      await _prefs!.remove('user_data');
      await _prefs!.remove('auth_token');
      _apiService.setToken('');
      print('SimpleAuth: User cleared from storage');
    } catch (e) {
      print('SimpleAuth: Error clearing user from storage: $e');
    }
  }

  // Login
  Future<bool> login(String email, String password) async {
    print('SimpleAuth: Starting login for: $email');
    state = state.copyWith(isLoading: true, error: null);

    try {
      final response = await _apiService.login(email, password);
      print('SimpleAuth: Login response: $response');

      if (response['success'] == true) {
        final token = response['data']['token'];
        final userData = response['data']['user'];
        final user = User.fromJson(userData);

        await _saveUserToStorage(user, token);
        state = state.copyWith(user: user, isLoading: false, error: null);

        print('SimpleAuth: Login successful for: ${user.name}');
        return true;
      } else {
        final error = response['message'] ?? 'فشل في تسجيل الدخول';
        state = state.copyWith(isLoading: false, error: error);
        print('SimpleAuth: Login failed: $error');
        return false;
      }
    } catch (e) {
      final error = 'خطأ في الاتصال: $e';
      state = state.copyWith(isLoading: false, error: error);
      print('SimpleAuth: Login error: $error');
      return false;
    }
  }

  // Register
  Future<bool> register(String name, String email, String password) async {
    print('SimpleAuth: Starting register for: $email');
    state = state.copyWith(isLoading: true, error: null);

    try {
      final response = await _apiService.register(name, email, password);
      print('SimpleAuth: Register response: $response');

      if (response['success'] == true) {
        final token = response['data']['token'];
        final userData = response['data']['user'];
        final user = User.fromJson(userData);

        await _saveUserToStorage(user, token);
        state = state.copyWith(user: user, isLoading: false, error: null);

        print('SimpleAuth: Register successful for: ${user.name}');
        return true;
      } else {
        final error = response['message'] ?? 'فشل في إنشاء الحساب';
        state = state.copyWith(isLoading: false, error: error);
        print('SimpleAuth: Register failed: $error');
        return false;
      }
    } catch (e) {
      final error = 'خطأ في الاتصال: $e';
      state = state.copyWith(isLoading: false, error: error);
      print('SimpleAuth: Register error: $error');
      return false;
    }
  }

  // Anonymous Login
  Future<bool> anonymousLogin() async {
    print('SimpleAuth: Starting anonymous login');
    state = state.copyWith(isLoading: true, error: null);

    try {
      final response = await _apiService.anonymousLogin();
      print('SimpleAuth: Anonymous login response: $response');

      if (response['success'] == true) {
        final token = response['data']['token'];
        final userData = response['data']['user'];
        final user = User.fromJson(userData);

        await _saveUserToStorage(user, token);
        state = state.copyWith(user: user, isLoading: false, error: null);

        print('SimpleAuth: Anonymous login successful for: ${user.name}');
        return true;
      } else {
        final error = response['message'] ?? 'فشل في الدخول كضيف';
        state = state.copyWith(isLoading: false, error: error);
        print('SimpleAuth: Anonymous login failed: $error');
        return false;
      }
    } catch (e) {
      final error = 'خطأ في الاتصال: $e';
      state = state.copyWith(isLoading: false, error: error);
      print('SimpleAuth: Anonymous login error: $error');
      return false;
    }
  }

  // Logout
  Future<void> logout() async {
    print('SimpleAuth: Starting logout');
    await _clearUserFromStorage();
    state = state.copyWith(user: null, isLoading: false, error: null);
    print('SimpleAuth: Logout completed');
  }

  // Clear error
  void clearError() {
    state = state.copyWith(error: null);
  }
}

// Providers
final simpleAuthProvider =
    StateNotifierProvider<SimpleAuthNotifier, SimpleAuthState>((ref) {
      final apiService = ApiService.instance;
      return SimpleAuthNotifier(apiService, null);
    });

final isAuthenticatedProvider = Provider<bool>((ref) {
  return ref.watch(simpleAuthProvider).isAuthenticated;
});

final currentUserProvider = Provider<User?>((ref) {
  return ref.watch(simpleAuthProvider).user;
});

final authLoadingProvider = Provider<bool>((ref) {
  return ref.watch(simpleAuthProvider).isLoading;
});

final authErrorProvider = Provider<String?>((ref) {
  return ref.watch(simpleAuthProvider).error;
});
