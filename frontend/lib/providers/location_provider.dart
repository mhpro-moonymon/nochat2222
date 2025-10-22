import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import '../models/user.dart';
import '../services/api_service.dart';
import '../services/location_service.dart';

class LocationProvider with ChangeNotifier {
  final ApiService _apiService = ApiService.instance;
  List<User> _nearbyUsers = [];
  List<User> _allUsers = [];
  bool _isLoading = false;
  String? _error;
  Position? _currentPosition;
  User? _currentUser;
  String _userFilter = 'nearby'; // 'nearby', 'online', 'all'

  List<User> get nearbyUsers => _nearbyUsers;
  List<User> get allUsers => _allUsers;
  bool get isLoading => _isLoading;
  String? get error => _error;
  Position? get currentPosition => _currentPosition;
  User? get currentUser => _currentUser;
  String get userFilter => _userFilter;

  // Get filtered users based on current filter
  List<User> get filteredUsers {
    switch (_userFilter) {
      case 'online':
        return _allUsers.where((user) => user.isOnline).toList();
      case 'all':
        return _allUsers;
      case 'nearby':
      default:
        return _nearbyUsers;
    }
  }

  Future<bool> updateUserLocation() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      // Get current location
      _currentPosition = await LocationService.getCurrentLocation();

      if (_currentPosition == null) {
        _error = 'Unable to get current location';
        return false;
      }

      // Get location name
      String? locationName = await LocationService.getLocationName(
        _currentPosition!.latitude,
        _currentPosition!.longitude,
      );

      // Update location on server
      await _apiService.updateLocation(
        _currentPosition!.latitude,
        _currentPosition!.longitude,
        locationName,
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

  Future<void> loadNearbyUsers() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _nearbyUsers = await _apiService.getUsersLocations();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadMapUsers() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _nearbyUsers = await _apiService.getMapUsers();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadSpecificUser(int userId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _nearbyUsers = await _apiService.getSpecificUser(userId);
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadAllUsers() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _allUsers = await _apiService.getAllUsers();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void setUserFilter(String filter) {
    _userFilter = filter;
    notifyListeners();
  }

  Future<void> loadUsersBasedOnFilter() async {
    // تحميل موقع المستخدم الحالي أولاً
    await loadMyLocation();

    switch (_userFilter) {
      case 'online':
      case 'all':
        await loadAllUsers();
        break;
      case 'nearby':
      default:
        await loadNearbyUsers();
        break;
    }
  }

  Future<bool> requestLocationPermission() async {
    try {
      return await LocationService.requestPermission();
    } catch (e) {
      _error = e.toString();
      return false;
    }
  }

  double? getDistanceToUser(User user) {
    if (_currentPosition == null ||
        user.latitude == null ||
        user.longitude == null) {
      return null;
    }

    return LocationService.calculateDistance(
      _currentPosition!.latitude,
      _currentPosition!.longitude,
      user.latitude!,
      user.longitude!,
    );
  }

  Future<void> loadMyLocation() async {
    try {
      _currentUser = await _apiService.getCurrentUser();

      // مسح _currentPosition أولاً
      _currentPosition = null;

      // تحديث _currentPosition إذا كان المستخدم لديه موقع محدد
      if (_currentUser?.latitude != null && _currentUser?.longitude != null) {
        _currentPosition = Position(
          latitude: _currentUser!.latitude!,
          longitude: _currentUser!.longitude!,
          timestamp: DateTime.now(),
          accuracy: 0,
          altitude: 0,
          altitudeAccuracy: 0,
          heading: 0,
          headingAccuracy: 0,
          speed: 0,
          speedAccuracy: 0,
        );
      }

      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  Future<bool> updateLocationToPoint(
    double latitude,
    double longitude,
    String? locationName,
  ) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      // Update location on server
      await _apiService.updateLocation(latitude, longitude, locationName);

      // Update current user data
      await loadMyLocation();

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

  // Get user statistics
  Map<String, int> getUserStats() {
    return {
      'nearby': _nearbyUsers.length,
      'online': _allUsers.where((user) => user.isOnline).length,
      'all': _allUsers.length,
    };
  }

  // Get current filter display name
  String getFilterDisplayName() {
    switch (_userFilter) {
      case 'online':
        return 'المتصل الآن';
      case 'all':
        return 'جميع المستخدمين';
      case 'nearby':
      default:
        return 'المستخدمين القريبين';
    }
  }
}
