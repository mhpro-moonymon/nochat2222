import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/riverpod/providers.dart';
import '../models/user.dart';
import '../models/product.dart';
import '../services/location_service.dart';
import '../services/api_service.dart';
import '../widgets/location_debug_widget.dart';
import '../widgets/base64_image_widget.dart';
import 'chat_screen.dart';
import 'services_products_screen.dart';

class WorkingMapScreen extends ConsumerStatefulWidget {
  final User? highlightUser;

  const WorkingMapScreen({super.key, this.highlightUser});

  @override
  ConsumerState<WorkingMapScreen> createState() => _WorkingMapScreenState();
}

class _WorkingMapScreenState extends ConsumerState<WorkingMapScreen>
    with WidgetsBindingObserver {
  final MapController _mapController = MapController();
  LatLng? _currentLocation;
  LatLng? _savedLocation;
  bool _isMapReady = false;
  Timer? _refreshTimer;
  Timer? _authCheckTimer;
  Timer? _locationCheckTimer;
  StreamSubscription? _locationSubscription;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });

    // Start periodic refresh to check for saved location
    // Only if not highlighting a specific user
    if (widget.highlightUser == null) {
      _refreshTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
        if (mounted && _isMapReady) {
          _checkForSavedLocation();
        }
      });

      // Also check when auth state changes
      _checkAuthAndLoadLocation();

      // Start periodic auth check
      _authCheckTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (mounted) {
          _checkAuthAndLoadLocation();
        }
      });

      // Listen to location provider changes
      _listenToLocationChanges();

      // Start location check timer
      _locationCheckTimer = Timer.periodic(const Duration(milliseconds: 500), (
        timer,
      ) {
        if (mounted) {
          _checkLocationProvider();
        }
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _refreshTimer?.cancel();
    _authCheckTimer?.cancel();
    _locationCheckTimer?.cancel();
    _locationSubscription?.cancel();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Reload data when dependencies change (e.g., when coming back from another screen)
    // But don't reload if we're highlighting a specific user
    if (widget.highlightUser == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _loadData();
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      // Reload data when app comes back to foreground
      // But don't reload if we're highlighting a specific user
      if (widget.highlightUser == null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _loadData();
        });
      }
    }
  }

  @override
  void didUpdateWidget(WorkingMapScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // If highlightUser changed, update the map
    if (oldWidget.highlightUser?.id != widget.highlightUser?.id) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_isMapReady) {
          _moveToCurrentLocation();
          _forceMapRefresh();
        }
      });
    }
  }

  Future<void> _loadData() async {
    // Load user's saved location first
    await ref.read(locationProvider.notifier).getCurrentLocation();

    // If highlighting a specific user, load only that user
    if (widget.highlightUser != null) {
      await ref
          .read(locationProvider.notifier)
          .getSpecificUser(widget.highlightUser!.id);
    } else {
      await ref.read(locationProvider.notifier).loadAllUsers();
    }

    // Set saved location from user data
    LatLng? newSavedLocation;
    final currentUser = ref.read(currentUserProvider);
    if (currentUser != null &&
        currentUser.latitude != null &&
        currentUser.longitude != null) {
      newSavedLocation = LatLng(currentUser.latitude!, currentUser.longitude!);
    }

    // Update state with saved location and current location
    setState(() {
      _savedLocation = newSavedLocation;

      // Use saved location if available, otherwise use GPS location
      if (_savedLocation != null) {
        _currentLocation = _savedLocation;
      } else if (ref.read(locationProvider).currentPosition != null) {
        _currentLocation = LatLng(
          ref.read(locationProvider).currentPosition!.latitude,
          ref.read(locationProvider).currentPosition!.longitude,
        );
      }
    });

    // Move map to current location or highlighted user
    _moveToCurrentLocation();
    _moveToLocationWhenReady();
  }

  void _checkLocationProvider() {
    // Check if we have a saved location but haven't set it yet
    final currentUser = ref.read(currentUserProvider);
    if (currentUser != null &&
        currentUser.latitude != null &&
        currentUser.longitude != null &&
        _savedLocation == null) {
      print(
        'Found saved location in LocationProvider: ${currentUser.latitude}, ${currentUser.longitude}',
      );

      final savedLocation = LatLng(
        currentUser.latitude!,
        currentUser.longitude!,
      );

      setState(() {
        _savedLocation = savedLocation;
        _currentLocation = savedLocation;
      });

      // Move map to saved location
      _moveToCurrentLocation();
    }
  }

  void _listenToLocationChanges() {
    // Create a stream that emits when currentUser changes
    _locationSubscription = Stream.periodic(const Duration(milliseconds: 500))
        .listen((_) {
          if (mounted && ref.read(currentUserProvider) != null) {
            _checkForSavedLocation();
          }
        });
  }

  void _checkAuthAndLoadLocation() async {
    // Wait a bit for auth to be ready
    await Future.delayed(const Duration(milliseconds: 500));

    if (!mounted) return;

    final isAuthenticated = ref.read(isAuthenticatedProvider);
    final currentUser = ref.read(currentUserProvider);

    if (isAuthenticated && currentUser == null) {
      try {
        await ref.read(locationProvider.notifier).getCurrentLocation();
        _checkForSavedLocation();
      } catch (e) {
        print('Error loading location after auth: $e');
      }
    }
  }

  void _checkForSavedLocation() async {
    // If we don't have current user data, try to load it
    if (ref.read(currentUserProvider) == null) {
      try {
        await ref.read(locationProvider.notifier).getCurrentLocation();
      } catch (e) {
        print('Error loading user location: $e');
        return;
      }
    }

    // Check if we have a saved location but current location is not set
    final currentUser = ref.read(currentUserProvider);
    if (currentUser != null &&
        currentUser.latitude != null &&
        currentUser.longitude != null &&
        _savedLocation == null) {
      // Load the saved location
      final savedLocation = LatLng(
        currentUser.latitude!,
        currentUser.longitude!,
      );

      setState(() {
        _savedLocation = savedLocation;
        _currentLocation = savedLocation;
      });

      // Move map to saved location
      _moveToCurrentLocation();
    }
  }

  void _moveToCurrentLocation() {
    if (!_isMapReady) return;

    if (widget.highlightUser != null &&
        widget.highlightUser!.latitude != null &&
        widget.highlightUser!.longitude != null) {
      // Move to highlighted user's location
      final userLocation = LatLng(
        widget.highlightUser!.latitude!,
        widget.highlightUser!.longitude!,
      );

      // Force map refresh by moving slightly and then to target
      _mapController.move(userLocation, 15.0);

      // Force a second move to ensure tiles load
      Future.delayed(const Duration(milliseconds: 100), () {
        if (_isMapReady) {
          _mapController.move(userLocation, 15.0);
        }
      });
    } else if (_currentLocation != null) {
      // Move to current user's location
      _mapController.move(_currentLocation!, 15.0);
    }
  }

  void _moveToLocationWhenReady() {
    // Try to move to location after a short delay to ensure map is ready
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted && _isMapReady) {
        _moveToCurrentLocation();
      }
    });

    // Additional refresh for highlighted user
    if (widget.highlightUser != null) {
      Future.delayed(const Duration(milliseconds: 1000), () {
        if (mounted && _isMapReady) {
          _forceMapRefresh();
        }
      });
    }
  }

  void _forceMapRefresh() {
    if (!_isMapReady) return;

    if (widget.highlightUser != null &&
        widget.highlightUser!.latitude != null &&
        widget.highlightUser!.longitude != null) {
      final userLocation = LatLng(
        widget.highlightUser!.latitude!,
        widget.highlightUser!.longitude!,
      );

      // Force refresh by moving to a slightly different position and back
      final offsetLocation = LatLng(
        userLocation.latitude + 0.0001,
        userLocation.longitude + 0.0001,
      );

      _mapController.move(offsetLocation, 15.0);

      Future.delayed(const Duration(milliseconds: 200), () {
        if (_isMapReady) {
          _mapController.move(userLocation, 15.0);
        }
      });
    }
  }

  LatLng _getInitialCenter() {
    // If highlighting a user, use their location as initial center
    if (widget.highlightUser != null &&
        widget.highlightUser!.latitude != null &&
        widget.highlightUser!.longitude != null) {
      return LatLng(
        widget.highlightUser!.latitude!,
        widget.highlightUser!.longitude!,
      );
    }

    // Use saved location if available, otherwise use current location or default
    return _savedLocation ??
        _currentLocation ??
        const LatLng(37.4219983, -122.084);
  }

  void _onMapTap(LatLng point) {
    // If we're highlighting a user, don't allow location updates
    if (widget.highlightUser != null) {
      return;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تحديد الموقع'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('خط العرض: ${point.latitude.toStringAsFixed(6)}'),
            Text('خط الطول: ${point.longitude.toStringAsFixed(6)}'),
            const SizedBox(height: 16),
            const Text('هل تريد تحديث موقعك إلى هذا المكان؟'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context, true); // إرجاع true عند تحديث الموقع
              await _updateLocationToPoint(point);
            },
            child: const Text('تحديث الموقع'),
          ),
        ],
      ),
    );
  }

  Future<void> _updateLocationToPoint(LatLng point) async {
    try {
      // Get location name for the new coordinates
      String? locationName = await LocationService.getLocationName(
        point.latitude,
        point.longitude,
      );

      // Update location on server with the new coordinates
      await ref
          .read(locationProvider.notifier)
          .updateLocation(point.latitude, point.longitude, locationName);

      // Update current location and saved location
      setState(() {
        _currentLocation = point;
        _savedLocation = point;
      });

      // Move map to new location
      _mapController.move(point, 15.0);

      // Reload data to refresh the map
      _loadData();

      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تم تحديث موقعك إلى: ${locationName ?? 'موقع جديد'}'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('فشل في تحديث الموقع: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _goToMyCity() async {
    try {
      // Get location provider

      // Always get the real current location, not saved location
      double? latitude;
      double? longitude;

      // Try to get current real location first
      try {
        final position = await LocationService.getCurrentLocation();
        if (position != null) {
          latitude = position.latitude;
          longitude = position.longitude;
          print('Got real current location: $latitude, $longitude');
        }
      } catch (e) {
        print('Error getting real current location: $e');
      }

      // If real location failed, try current position from provider
      final locationState = ref.read(locationProvider);
      if (latitude == null && locationState.currentPosition != null) {
        latitude = locationState.currentPosition!.latitude;
        longitude = locationState.currentPosition!.longitude;
        print('Using current position from provider: $latitude, $longitude');
      }

      if (latitude == null || longitude == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'لا يمكن الحصول على موقعك. تأكد من تفعيل صلاحيات الموقع.',
            ),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      // Get city name from location
      String? cityName = await LocationService.getLocationName(
        latitude,
        longitude,
      );

      if (cityName == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('لا يمكن تحديد اسم المدينة'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      // Add random offset for privacy (between 0.5 to 2 km)
      final random = Random();
      final distanceKm = 0.5 + random.nextDouble() * 1.5; // 0.5 to 2 km
      final bearing = random.nextDouble() * 360; // Random direction

      // Calculate offset coordinates
      final offsetLat =
          latitude + (distanceKm / 111.0) * cos(bearing * pi / 180);
      final offsetLng =
          longitude +
          (distanceKm / (111.0 * cos(latitude * pi / 180))) *
              sin(bearing * pi / 180);

      final cityLocation = LatLng(offsetLat, offsetLng);

      // Move map to city location
      _mapController.move(cityLocation, 12.0);

      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تم تحديد موقعك الحقيقي في $cityName'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      print('Error in _goToMyCity: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('فشل في الانتقال إلى المدينة: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Map<ProductType, int> _getUserProductCounts(User user) {
    return {
      ProductType.post: user.postsCount ?? 0,
      ProductType.product: user.productsCount ?? 0,
      ProductType.service: user.servicesCount ?? 0,
      ProductType.offer: user.offersCount ?? 0,
    };
  }

  String _formatDistance(double? distance) {
    if (distance == null) return 'غير محدد';

    if (distance < 100) {
      return '${distance.toStringAsFixed(0)} م';
    } else if (distance < 1000) {
      return '${distance.toStringAsFixed(0)} م';
    } else if (distance < 10000) {
      return '${(distance / 1000).toStringAsFixed(1)} كم';
    } else {
      return '${(distance / 1000).toStringAsFixed(0)} كم';
    }
  }

  // دالة لإنشاء أيقونة الجنس
  Widget? _buildGenderIcon(User user) {
    if (user.gender == null || user.gender!.isEmpty) {
      return null; // لا تظهر أيقونة إذا لم يكن الجنس محدد
    }

    if (user.gender == 'male') {
      // رمز الذكر: ♂
      return const Text(
        '♂',
        style: TextStyle(
          color: Colors.blue,
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
      );
    } else if (user.gender == 'female') {
      // رمز الأنثى: ♀
      return const Text(
        '♀',
        style: TextStyle(
          color: Colors.pink,
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
      );
    }

    return null;
  }

  Widget _buildStatChip(
    String label,
    int count,
    Color color,
    IconData icon,
    VoidCallback? onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
            Text(
              '$count',
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
            const SizedBox(width: 2),
            Text(label, style: TextStyle(color: color, fontSize: 10)),
          ],
        ),
      ),
    );
  }

  void _navigateToServicesTab(ProductType type, {User? targetUser}) {
    Navigator.pop(context); // إغلاق dialog أولاً
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ServicesProductsScreen(
          initialFilter: type,
          targetUserId: targetUser?.id.toString(),
          targetUserName: targetUser?.name,
        ),
      ),
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          targetUser != null
              ? 'تم عرض ${type.displayName} لـ ${targetUser.name}'
              : 'تم الانتقال إلى ${type.displayName}',
        ),
        duration: const Duration(seconds: 2),
        backgroundColor: Colors.blue,
      ),
    );
  }

  Widget _buildProductStats(User user) {
    final stats = _getUserProductCounts(user);

    // إنشاء قائمة بالإحصائيات الموجودة فقط (أكبر من 0)
    final List<Widget> statChips = [];

    if (stats[ProductType.post]! > 0) {
      statChips.add(
        _buildStatChip(
          'بوستات',
          stats[ProductType.post]!,
          Colors.purple,
          Icons.article,
          () => _navigateToServicesTab(ProductType.post, targetUser: user),
        ),
      );
    }

    if (stats[ProductType.product]! > 0) {
      statChips.add(
        _buildStatChip(
          'منتجات',
          stats[ProductType.product]!,
          Colors.blue,
          Icons.shopping_bag,
          () => _navigateToServicesTab(ProductType.product, targetUser: user),
        ),
      );
    }

    if (stats[ProductType.service]! > 0) {
      statChips.add(
        _buildStatChip(
          'خدمات',
          stats[ProductType.service]!,
          Colors.green,
          Icons.build,
          () => _navigateToServicesTab(ProductType.service, targetUser: user),
        ),
      );
    }

    if (stats[ProductType.offer]! > 0) {
      statChips.add(
        _buildStatChip(
          'عروض',
          stats[ProductType.offer]!,
          Colors.orange,
          Icons.local_offer,
          () => _navigateToServicesTab(ProductType.offer, targetUser: user),
        ),
      );
    }

    // إذا لم توجد أي إحصائيات، لا نعرض القسم
    if (statChips.isEmpty) {
      return const SizedBox.shrink();
    }

    return Wrap(spacing: 8, runSpacing: 8, children: statChips);
  }

  void _showUserInfo(User user) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Stack(
                    children: [
                      CircleAvatar(
                        radius: 30,
                        backgroundColor: user.isOnline
                            ? Colors.green
                            : Colors.grey,
                        child: user.profileImageBase64 != null
                            ? Base64ProfileImage(
                                base64Data: user.profileImageBase64,
                                size: 60.0,
                              )
                            : user.profileImage != null
                            ? ClipOval(
                                child: Image.network(
                                  ApiService.buildImageUrl(user.profileImage!),
                                  width: 60,
                                  height: 60,
                                  fit: BoxFit.cover,
                                  loadingBuilder:
                                      (context, child, loadingProgress) {
                                        if (loadingProgress == null)
                                          return child;
                                        return Container(
                                          width: 60,
                                          height: 60,
                                          color: user.isOnline
                                              ? Colors.green
                                              : Colors.grey,
                                          child: const Center(
                                            child: CircularProgressIndicator(
                                              color: Colors.white,
                                              strokeWidth: 2,
                                            ),
                                          ),
                                        );
                                      },
                                  errorBuilder: (context, error, stackTrace) {
                                    return Container(
                                      width: 60,
                                      height: 60,
                                      color: user.isOnline
                                          ? Colors.green
                                          : Colors.grey,
                                      child: Center(
                                        child: Text(
                                          (user.nickname ?? user.name)
                                              .substring(0, 1)
                                              .toUpperCase(),
                                          style: const TextStyle(
                                            fontSize: 24,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              )
                            : Text(
                                (user.nickname ?? user.name)
                                    .substring(0, 1)
                                    .toUpperCase(),
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                      ),
                      // أيقونة الجنس في الزاوية العلوية اليسرى
                      if (_buildGenderIcon(user) != null)
                        Positioned(
                          left: 0,
                          top: 0,
                          child: _buildGenderIcon(user)!,
                        ),
                    ],
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          (user.nickname ?? user.name),
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          user.isOnline ? 'متصل' : 'غير متصل',
                          style: TextStyle(
                            color: user.isOnline ? Colors.green : Colors.grey,
                          ),
                        ),
                        if (user.age != null) Text('العمر: ${user.age}'),
                        if (user.height != null)
                          Text('الطول: ${user.height} سم'),
                        if (user.weight != null)
                          Text('الوزن: ${user.weight} كغ'),
                        if (user.bio != null) Text('نبذة: ${user.bio}'),
                        if (user.locationName != null)
                          Text('الموقع: ${user.locationName}'),
                        // عرض المسافة
                        Builder(
                          builder: (context) {
                            final distance = ref
                                .read(locationProvider.notifier)
                                .getDistanceToUser(user);
                            if (distance != null) {
                              return Text(
                                'المسافة: ${_formatDistance(distance)}',
                                style: const TextStyle(
                                  color: Colors.blue,
                                  fontWeight: FontWeight.bold,
                                ),
                              );
                            }
                            return const SizedBox.shrink();
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // إحصائيات المنتجات
              _buildProductStats(user),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ChatScreen(user: user),
                      ),
                    );
                  },
                  child: const Text('بدء محادثة'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final locationState = ref.watch(locationProvider);
    final isAuthenticated = ref.watch(isAuthenticatedProvider);
    final currentUser = ref.watch(currentUserProvider);

    // Reload data when auth state changes
    // But don't reload if we're highlighting a specific user
    if (isAuthenticated &&
        locationState.currentUser == null &&
        widget.highlightUser == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _loadData();
      });
    }

    // Also check for saved location when auth is ready
    if (isAuthenticated && currentUser != null && _savedLocation == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _checkForSavedLocation();
      });
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.highlightUser != null
              ? 'موقع ${widget.highlightUser!.nickname ?? widget.highlightUser!.name}'
              : 'الخريطة',
        ),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: widget.highlightUser == null
            ? [
                IconButton(
                  icon: const Icon(Icons.my_location),
                  onPressed: _goToMyCity,
                  tooltip: 'تحديد موقعي الحقيقي',
                ),
                IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: _loadData,
                ),
              ]
            : [
                IconButton(
                  icon: const Icon(Icons.chat),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            ChatScreen(user: widget.highlightUser!),
                      ),
                    );
                  },
                ),
              ],
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _getInitialCenter(),
              initialZoom: 15.0,
              minZoom: 5.0,
              maxZoom: 18.0,
              onMapReady: () {
                setState(() {
                  _isMapReady = true;
                });
                // Load data and move to saved location or current location
                _loadData();
              },
              onTap: (tapPosition, point) {
                _onMapTap(point);
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.frontend',
                maxZoom: 18,
                subdomains: const ['a', 'b', 'c'],
              ),
              MarkerLayer(
                markers: [
                  // Current user location
                  if (_currentLocation != null)
                    Marker(
                      point: _currentLocation!,
                      width: 50,
                      height: 50,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.blue,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.blue.withOpacity(0.3),
                              spreadRadius: 5,
                              blurRadius: 10,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.my_location,
                          color: Colors.white,
                          size: 25,
                        ),
                      ),
                    ),
                  // Other users
                  ...ref
                      .watch(locationProvider)
                      .nearbyUsers
                      .map((user) {
                        if (user.latitude != null && user.longitude != null) {
                          return Marker(
                            point: LatLng(user.latitude!, user.longitude!),
                            width: 50,
                            height: 50,
                            child: GestureDetector(
                              onTap: () => _showUserInfo(user),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: user.isOnline
                                      ? Colors.green
                                      : Colors.grey,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 3,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color:
                                          (user.isOnline
                                                  ? Colors.green
                                                  : Colors.grey)
                                              .withOpacity(0.3),
                                      spreadRadius: 3,
                                      blurRadius: 8,
                                    ),
                                  ],
                                ),
                                child: Stack(
                                  children: [
                                    Center(
                                      child: user.profileImageBase64 != null
                                          ? Base64ProfileImage(
                                              base64Data:
                                                  user.profileImageBase64,
                                              size: 44.0,
                                            )
                                          : user.profileImage != null
                                          ? ClipOval(
                                              child: Image.network(
                                                ApiService.buildImageUrl(
                                                  user.profileImage!,
                                                ),
                                                width: 44,
                                                height: 44,
                                                fit: BoxFit.cover,
                                                loadingBuilder:
                                                    (
                                                      context,
                                                      child,
                                                      loadingProgress,
                                                    ) {
                                                      if (loadingProgress ==
                                                          null)
                                                        return child;
                                                      return Container(
                                                        width: 44,
                                                        height: 44,
                                                        color: user.isOnline
                                                            ? Colors.green
                                                            : Colors.grey,
                                                        child: const Center(
                                                          child:
                                                              CircularProgressIndicator(
                                                                color: Colors
                                                                    .white,
                                                                strokeWidth: 2,
                                                              ),
                                                        ),
                                                      );
                                                    },
                                                errorBuilder:
                                                    (
                                                      context,
                                                      error,
                                                      stackTrace,
                                                    ) {
                                                      return Container(
                                                        width: 44,
                                                        height: 44,
                                                        color: user.isOnline
                                                            ? Colors.green
                                                            : Colors.grey,
                                                        child: Center(
                                                          child: Text(
                                                            (user.nickname ??
                                                                    user.name)
                                                                .substring(0, 1)
                                                                .toUpperCase(),
                                                            style:
                                                                const TextStyle(
                                                                  color: Colors
                                                                      .white,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .bold,
                                                                  fontSize: 18,
                                                                ),
                                                          ),
                                                        ),
                                                      );
                                                    },
                                              ),
                                            )
                                          : Text(
                                              (user.nickname ?? user.name)
                                                  .substring(0, 1)
                                                  .toUpperCase(),
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 18,
                                              ),
                                            ),
                                    ),
                                    // أيقونة الجنس في الزاوية العلوية اليمنى
                                    if (_buildGenderIcon(user) != null)
                                      Positioned(
                                        top: 0,
                                        right: 0,
                                        child: Container(
                                          padding: const EdgeInsets.all(2),
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: user.isOnline
                                                  ? Colors.green
                                                  : Colors.grey,
                                              width: 1,
                                            ),
                                          ),
                                          child: _buildGenderIcon(user)!,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }
                        return null;
                      })
                      .where((marker) => marker != null)
                      .cast<Marker>(),
                ],
              ),
            ],
          ),
          // Loading indicator
          if (ref.watch(locationProvider).isLoading)
            Container(
              color: Colors.black.withOpacity(0.3),
              child: const Center(
                child: CircularProgressIndicator(color: Colors.blue),
              ),
            ),
          // Error message
          if (ref.watch(locationProvider).error != null)
            Positioned(
              top: 10,
              left: 16,
              right: 16,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.red,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error, color: Colors.white),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        ref.watch(locationProvider).error!,
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: () {
                        ref.read(locationProvider.notifier).clearError();
                      },
                    ),
                  ],
                ),
              ),
            ),
          // Location debug widget
          const Positioned(
            bottom: 16,
            left: 16,
            right: 16,
            child: LocationDebugWidget(),
          ),
        ],
      ),
    );
  }
}
