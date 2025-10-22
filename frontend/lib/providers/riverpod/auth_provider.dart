import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../../models/user.dart';
import '../../services/api_service.dart';

// Provider for SharedPreferences
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('SharedPreferences must be overridden');
});

// Provider for ApiService
final apiServiceProvider = Provider<ApiService>((ref) {
  return ApiService.instance;
});

// Auth State class
class AuthState {
  final User? currentUser;
  final bool isLoading;
  final String? error;
  final bool isOffline;

  const AuthState({
    this.currentUser,
    this.isLoading = false,
    this.error,
    this.isOffline = false,
  });

  AuthState copyWith({
    User? currentUser,
    bool? isLoading,
    String? error,
    bool? isOffline,
  }) {
    return AuthState(
      currentUser: currentUser,
      isLoading: isLoading ?? this.isLoading,
      error: error,
      isOffline: isOffline ?? this.isOffline,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AuthState &&
        other.currentUser == currentUser &&
        other.isLoading == isLoading &&
        other.error == error &&
        other.isOffline == isOffline;
  }

  @override
  int get hashCode {
    return currentUser.hashCode ^
        isLoading.hashCode ^
        error.hashCode ^
        isOffline.hashCode;
  }
}

// Auth Notifier
class AuthNotifier extends StateNotifier<AuthState> {
  final ApiService _apiService;
  final SharedPreferences _prefs;

  AuthNotifier(this._apiService, this._prefs) : super(const AuthState()) {
    // Initialize auth state immediately
    _initializeAuthSync();
  }

  void _initializeAuthSync() {
    try {
      final token = _prefs.getString('auth_token');
      if (token != null) {
        print(
          'AuthProvider: Loading token from storage: ${token.substring(0, 10)}...',
        );
        _apiService.setToken(token);

        // Load user from local storage immediately
        final user = _loadUserDataLocallySync();
        if (user != null) {
          state = AuthState(
            currentUser: user,
            isLoading: false,
            error: null,
            isOffline: false,
          );
          print('AuthProvider: User loaded from local storage: ${user.name}');
        }
      }
    } catch (e) {
      print('AuthProvider: Error in sync initialization: $e');
    }
  }

  User? _loadUserDataLocallySync() {
    try {
      final userJson = _prefs.getString('user_data');
      if (userJson != null) {
        final userMap = json.decode(userJson);
        return User.fromJson(userMap);
      }
    } catch (e) {
      print('AuthProvider: Error loading user data locally (sync): $e');
    }
    return null;
  }

  Future<void> _initializeAuth() async {
    try {
      state = AuthState(
        currentUser: state.currentUser,
        isLoading: true,
        error: state.error,
        isOffline: state.isOffline,
      );

      final token = _prefs.getString('auth_token');

      if (token != null) {
        print(
          'AuthProvider: Loading token from storage: ${token.substring(0, 10)}...',
        );
        _apiService.setToken(token);

        // Try to get user data
        try {
          final user = await _apiService.getCurrentUser();
          print('AuthProvider: User loaded successfully');
          state = AuthState(
            currentUser: user,
            isLoading: false,
            error: null,
            isOffline: false,
          );
        } catch (e) {
          print('AuthProvider: Failed to load user: $e');
          // Load from local storage as fallback
          final user = await _loadUserDataLocally();
          state = AuthState(
            currentUser: user,
            isLoading: false,
            error: null,
            isOffline: false,
          );
        }
      } else {
        print('AuthProvider: No token found in storage');
        state = AuthState(
          currentUser: state.currentUser,
          isLoading: false,
          error: state.error,
          isOffline: state.isOffline,
        );
      }
    } catch (e) {
      print('AuthProvider: Error during initialization: $e');
      state = AuthState(
        currentUser: state.currentUser,
        isLoading: false,
        error: e.toString(),
        isOffline: state.isOffline,
      );
    }
  }

  Future<User?> _loadUserDataLocally() async {
    try {
      final userJson = _prefs.getString('user_data');
      if (userJson != null) {
        final userMap = json.decode(userJson);
        return User.fromJson(userMap);
      }
    } catch (e) {
      print('AuthProvider: Error loading user data locally: $e');
    }
    return null;
  }

  Future<void> _saveUserDataLocally(User user, [String? token]) async {
    try {
      final userJson = json.encode(user.toJson());
      await _prefs.setString('user_data', userJson);
      if (token != null) {
        await _prefs.setString('auth_token', token);
      }
    } catch (e) {
      print('AuthProvider: Error saving user data locally: $e');
    }
  }

  Future<bool> login(String email, String password) async {
    try {
      print('AuthProvider: Starting login for email: $email');
      state = AuthState(
        currentUser: state.currentUser,
        isLoading: true,
        error: null,
        isOffline: false,
      );

      final response = await _apiService.login(email, password);
      print('AuthProvider: Login response: $response');

      if (response['success'] == true) {
        final token = response['data']['token'];
        final userData = response['data']['user'];
        print('AuthProvider: Token: $token, UserData: $userData');

        // Save token (same as anonymous login)
        _apiService.setToken(token);

        // Create user object
        final user = User.fromJson(userData);
        await _saveUserDataLocally(user, token);

        // Update state directly (same as anonymous login)
        state = AuthState(
          currentUser: user,
          isLoading: false,
          error: null,
          isOffline: false,
        );

        print('AuthProvider: Login successful');
        print(
          'AuthProvider: Final login state - currentUser: ${state.currentUser?.name}, isLoading: ${state.isLoading}, error: ${state.error}',
        );
        return true;
      } else {
        print('AuthProvider: Login failed: ${response['message']}');
        state = AuthState(
          currentUser: null,
          isLoading: false,
          error: response['message'] ?? 'فشل في تسجيل الدخول',
          isOffline: false,
        );
        return false;
      }
    } catch (e) {
      print('AuthProvider: Login error: $e');
      state = AuthState(
        currentUser: null,
        isLoading: false,
        error: 'خطأ في الاتصال: $e',
        isOffline: false,
      );
      return false;
    }
  }

  Future<bool> register(String name, String email, String password) async {
    try {
      state = AuthState(
        currentUser: state.currentUser,
        isLoading: true,
        error: null,
        isOffline: false,
      );

      final response = await _apiService.register(name, email, password);

      if (response['success'] == true) {
        final token = response['data']['token'];
        final userData = response['data']['user'];

        // Save token (same as anonymous login)
        _apiService.setToken(token);

        // Create user object
        final user = User.fromJson(userData);
        await _saveUserDataLocally(user, token);

        // Update state directly
        state = AuthState(
          currentUser: user,
          isLoading: false,
          error: null,
          isOffline: false,
        );
        print('AuthProvider: Register successful');
        print(
          'AuthProvider: Final register state - currentUser: ${state.currentUser?.name}, isLoading: ${state.isLoading}, error: ${state.error}',
        );

        return true;
      } else {
        state = AuthState(
          currentUser: null,
          isLoading: false,
          error: response['message'] ?? 'فشل في إنشاء الحساب',
          isOffline: false,
        );
        return false;
      }
    } catch (e) {
      print('AuthProvider: Register error: $e');
      state = AuthState(
        currentUser: null,
        isLoading: false,
        error: 'خطأ في الاتصال: $e',
        isOffline: false,
      );
      return false;
    }
  }

  Future<bool> createAnonymousUser() async {
    try {
      print('AuthProvider: Starting create anonymous user...');
      state = AuthState(
        currentUser: state.currentUser,
        isLoading: true,
        error: null,
        isOffline: false,
      );

      final response = await _apiService.anonymousLogin();
      print('AuthProvider: Anonymous login response: $response');

      if (response['success'] == true) {
        final token = response['data']['token'];
        final userData = response['data']['user'];
        print('AuthProvider: Token: $token, UserData: $userData');

        // Save token
        _apiService.setToken(token);

        // Create user object
        final user = User.fromJson(userData);
        await _saveUserDataLocally(user, token);

        // Update state directly
        state = AuthState(
          currentUser: user,
          isLoading: false,
          error: null,
          isOffline: false,
        );

        print('AuthProvider: Anonymous user created successfully');
        print(
          'AuthProvider: Final anonymous state - currentUser: ${state.currentUser?.name}, isLoading: ${state.isLoading}, error: ${state.error}',
        );
        return true;
      } else {
        print('AuthProvider: Anonymous login failed: ${response['message']}');
        state = AuthState(
          currentUser: null,
          isLoading: false,
          error: response['message'] ?? 'فشل في إنشاء المستخدم المجهول',
          isOffline: false,
        );
        return false;
      }
    } catch (e) {
      print('AuthProvider: Create anonymous user error: $e');
      state = AuthState(
        currentUser: null,
        isLoading: false,
        error: 'خطأ في الاتصال: $e',
        isOffline: false,
      );
      return false;
    }
  }

  Future<bool> convertToRegularAccount(
    String name,
    String email,
    String password,
  ) async {
    try {
      state = AuthState(
        currentUser: state.currentUser,
        isLoading: true,
        error: null,
        isOffline: false,
      );

      final user = await _apiService.convertToRegularAccount(
        name,
        email,
        password,
      );
      await _saveUserDataLocally(user);

      state = AuthState(
        currentUser: user,
        isLoading: false,
        error: null,
        isOffline: false,
      );

      return true;
    } catch (e) {
      print('AuthProvider: Convert to regular account error: $e');
      state = AuthState(
        currentUser: state.currentUser,
        isLoading: false,
        error: 'خطأ في الاتصال: $e',
        isOffline: state.isOffline,
      );
      return false;
    }
  }

  Future<bool> updateProfile(Map<String, dynamic> profileData) async {
    try {
      state = AuthState(
        currentUser: state.currentUser,
        isLoading: true,
        error: null,
        isOffline: false,
      );

      final user = await _apiService.updateProfile(profileData);
      await _saveUserDataLocally(user);

      state = AuthState(
        currentUser: user,
        isLoading: false,
        error: null,
        isOffline: false,
      );

      return true;
    } catch (e) {
      print('AuthProvider: Update profile error: $e');
      state = AuthState(
        currentUser: state.currentUser,
        isLoading: false,
        error: 'خطأ في الاتصال: $e',
        isOffline: state.isOffline,
      );
      return false;
    }
  }

  Future<void> logout() async {
    try {
      print('AuthProvider: Starting logout process...');

      // Clear token from API service first
      _apiService.setToken('');
      print('AuthProvider: Token cleared from API service');

      // Clear local storage
      await _prefs.remove('auth_token');
      await _prefs.remove('user_data');
      print('AuthProvider: Local storage cleared');

      // Clear all state immediately - this should trigger UI rebuild
      state = AuthState(
        currentUser: null,
        isLoading: false,
        error: null,
        isOffline: false,
      );
      print('AuthProvider: State cleared, user logged out successfully');
      print(
        'AuthProvider: Final state - currentUser: ${state.currentUser}, isLoading: ${state.isLoading}',
      );
      print('AuthProvider: Logout completed at ${DateTime.now()}');
    } catch (e) {
      print('AuthProvider: Logout error: $e');
      state = AuthState(
        currentUser: state.currentUser,
        isLoading: false,
        error: 'خطأ في تسجيل الخروج: $e',
        isOffline: state.isOffline,
      );
    }
  }

  void setCurrentUser(User user) {
    state = AuthState(
      currentUser: user,
      isLoading: state.isLoading,
      error: state.error,
      isOffline: state.isOffline,
    );
    _saveUserDataLocally(user);
  }

  void clearError() {
    state = AuthState(
      currentUser: state.currentUser,
      isLoading: state.isLoading,
      error: null,
      isOffline: state.isOffline,
    );
  }
}

// Auth Provider
final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final apiService = ref.watch(apiServiceProvider);
  final prefs = ref.watch(sharedPreferencesProvider);

  return AuthNotifier(apiService, prefs);
});

// Convenience providers
final currentUserProvider = Provider<User?>((ref) {
  final currentUser = ref.watch(authProvider).currentUser;
  print('currentUserProvider: currentUser=$currentUser');
  return currentUser;
});

final isAuthenticatedProvider = Provider<bool>((ref) {
  final currentUser = ref.watch(authProvider).currentUser;
  final isAuthenticated = currentUser != null;
  print(
    'isAuthenticatedProvider: currentUser=$currentUser, isAuthenticated=$isAuthenticated',
  );
  return isAuthenticated;
});

final authLoadingProvider = Provider<bool>((ref) {
  return ref.watch(authProvider).isLoading;
});

final authErrorProvider = Provider<String?>((ref) {
  return ref.watch(authProvider).error;
});
