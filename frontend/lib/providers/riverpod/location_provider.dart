import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import '../../models/user.dart';
import '../../services/api_service.dart';
import '../../services/location_service.dart';
import 'auth_provider.dart';

// Location State class
class LocationState {
  final List<User> nearbyUsers;
  final List<User> allUsers;
  final bool isLoading;
  final String? error;
  final Position? currentPosition;
  final User? currentUser;
  final String userFilter; // 'nearby', 'online', 'all'

  const LocationState({
    this.nearbyUsers = const [],
    this.allUsers = const [],
    this.isLoading = false,
    this.error,
    this.currentPosition,
    this.currentUser,
    this.userFilter = 'nearby',
  });

  LocationState copyWith({
    List<User>? nearbyUsers,
    List<User>? allUsers,
    bool? isLoading,
    String? error,
    Position? currentPosition,
    User? currentUser,
    String? userFilter,
  }) {
    return LocationState(
      nearbyUsers: nearbyUsers ?? this.nearbyUsers,
      allUsers: allUsers ?? this.allUsers,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
      currentPosition: currentPosition ?? this.currentPosition,
      currentUser: currentUser ?? this.currentUser,
      userFilter: userFilter ?? this.userFilter,
    );
  }

  // Get filtered users based on current filter
  List<User> get filteredUsers {
    switch (userFilter) {
      case 'online':
        return allUsers.where((user) => user.isOnline).toList();
      case 'all':
        return allUsers;
      case 'nearby':
      default:
        return nearbyUsers;
    }
  }
}

// Location Notifier
class LocationNotifier extends StateNotifier<LocationState> {
  final ApiService _apiService;
  final Ref _ref;

  LocationNotifier(this._apiService, this._ref) : super(const LocationState()) {
    _initializeLocation();
  }

  Future<void> _initializeLocation() async {
    try {
      // Get current user from auth provider
      final currentUser = _ref.read(currentUserProvider);
      if (currentUser != null) {
        state = state.copyWith(currentUser: currentUser);
      }

      // Get current position
      await getCurrentLocation();
    } catch (e) {
      print('LocationProvider: Initialization error: $e');
      state = state.copyWith(error: 'خطأ في تهيئة خدمة الموقع: $e');
    }
  }

  Future<void> getCurrentLocation() async {
    try {
      print('LocationProvider: Starting getCurrentLocation...');
      state = state.copyWith(isLoading: true, error: null);

      final position = await LocationService.getCurrentLocation();

      if (position == null) {
        throw Exception('لم يتم الحصول على الموقع');
      }

      print(
        'LocationProvider: Location obtained: ${position.latitude}, ${position.longitude}',
      );

      state = state.copyWith(
        currentPosition: position,
        isLoading: false,
        error: null,
      );

      // Load nearby users after getting location
      print('LocationProvider: Loading nearby users...');
      await loadNearbyUsers();
      print('LocationProvider: getCurrentLocation completed successfully');
    } catch (e) {
      print('LocationProvider: Get current location error: $e');
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> updateLocation(
    double latitude,
    double longitude,
    String? locationName,
  ) async {
    try {
      state = state.copyWith(isLoading: true, error: null);

      final updatedUser = await _apiService.updateLocation(
        latitude,
        longitude,
        locationName,
      );

      // Update current user location
      _ref.read(authProvider.notifier).setCurrentUser(updatedUser);
      state = state.copyWith(currentUser: updatedUser);

      state = state.copyWith(isLoading: false, error: null);

      // Reload nearby users
      await loadNearbyUsers();
    } catch (e) {
      print('LocationProvider: Update location error: $e');
      state = state.copyWith(isLoading: false, error: 'خطأ في الاتصال: $e');
    }
  }

  Future<void> clearLocation() async {
    try {
      state = state.copyWith(isLoading: true, error: null);

      // Update current user location locally
      final currentUser = _ref.read(currentUserProvider);
      if (currentUser != null) {
        final updatedUser = currentUser.copyWith(
          latitude: null,
          longitude: null,
          locationName: null,
          lastLocationUpdate: null,
        );
        _ref.read(authProvider.notifier).setCurrentUser(updatedUser);
        state = state.copyWith(currentUser: updatedUser);
      }

      state = state.copyWith(isLoading: false, error: null);
    } catch (e) {
      print('LocationProvider: Clear location error: $e');
      state = state.copyWith(isLoading: false, error: 'خطأ في الاتصال: $e');
    }
  }

  Future<void> loadNearbyUsers() async {
    try {
      state = state.copyWith(isLoading: true, error: null);

      final users = await _apiService.getMapUsers();

      state = state.copyWith(nearbyUsers: users, isLoading: false, error: null);
    } catch (e) {
      print('LocationProvider: Load nearby users error: $e');
      state = state.copyWith(isLoading: false, error: 'خطأ في الاتصال: $e');
    }
  }

  Future<void> loadAllUsers() async {
    try {
      state = state.copyWith(isLoading: true, error: null);

      final users = await _apiService.getAllUsers();

      state = state.copyWith(allUsers: users, isLoading: false, error: null);
    } catch (e) {
      print('LocationProvider: Load all users error: $e');
      state = state.copyWith(isLoading: false, error: 'خطأ في الاتصال: $e');
    }
  }

  Future<User?> getSpecificUser(int userId) async {
    try {
      final user = await _apiService.getUser(userId);
      return user;
    } catch (e) {
      print('LocationProvider: Get specific user error: $e');
      state = state.copyWith(error: 'خطأ في الاتصال: $e');
      return null;
    }
  }

  void setUserFilter(String filter) {
    state = state.copyWith(userFilter: filter);
  }

  void clearError() {
    state = state.copyWith(error: null);
  }

  // Load users based on current filter
  Future<void> loadUsersBasedOnFilter() async {
    switch (state.userFilter) {
      case 'nearby':
        await loadNearbyUsers();
        break;
      case 'online':
        await loadAllUsers();
        break;
      case 'all':
        await loadAllUsers();
        break;
    }
  }

  // Get distance to a specific user
  double? getDistanceToUser(User user) {
    if (state.currentPosition == null ||
        user.latitude == null ||
        user.longitude == null) {
      return null;
    }

    return Geolocator.distanceBetween(
      state.currentPosition!.latitude,
      state.currentPosition!.longitude,
      user.latitude!,
      user.longitude!,
    );
  }

  // Get filter display name
  String getFilterDisplayName() {
    switch (state.userFilter) {
      case 'nearby':
        return 'المستخدمين القريبين';
      case 'online':
        return 'المتصل الآن';
      case 'all':
        return 'جميع المستخدمين';
      default:
        return 'المستخدمين';
    }
  }

  void refreshUsers() {
    if (state.userFilter == 'nearby') {
      loadNearbyUsers();
    } else {
      loadAllUsers();
    }
  }
}

// Location Provider
final locationProvider = StateNotifierProvider<LocationNotifier, LocationState>(
  (ref) {
    final apiService = ref.watch(apiServiceProvider);

    return LocationNotifier(apiService, ref);
  },
);

// Convenience providers
final nearbyUsersProvider = Provider<List<User>>((ref) {
  return ref.watch(locationProvider).nearbyUsers;
});

final allUsersProvider = Provider<List<User>>((ref) {
  return ref.watch(locationProvider).allUsers;
});

final filteredUsersProvider = Provider<List<User>>((ref) {
  return ref.watch(locationProvider).filteredUsers;
});

final locationLoadingProvider = Provider<bool>((ref) {
  return ref.watch(locationProvider).isLoading;
});

final locationErrorProvider = Provider<String?>((ref) {
  return ref.watch(locationProvider).error;
});

final currentPositionProvider = Provider<Position?>((ref) {
  return ref.watch(locationProvider).currentPosition;
});

final userFilterProvider = Provider<String>((ref) {
  return ref.watch(locationProvider).userFilter;
});
