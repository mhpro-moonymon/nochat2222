import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';

class LocationService {
  static Future<Position?> getCurrentLocation() async {
    try {
      print('LocationService: Starting location request...');

      // Check if location services are enabled
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      print('LocationService: Location services enabled: $serviceEnabled');

      if (!serviceEnabled) {
        print('LocationService: Location services are disabled');
        throw Exception('خدمات الموقع معطلة. يرجى تفعيلها من إعدادات الجهاز.');
      }

      // Check location permissions
      LocationPermission permission = await Geolocator.checkPermission();
      print('LocationService: Current permission: $permission');

      if (permission == LocationPermission.denied) {
        print('LocationService: Requesting location permission...');
        permission = await Geolocator.requestPermission();
        print('LocationService: Permission after request: $permission');

        if (permission == LocationPermission.denied) {
          print('LocationService: Location permissions are denied');
          throw Exception(
            'تم رفض صلاحية الموقع. يرجى السماح بالوصول للموقع من إعدادات التطبيق.',
          );
        }
      }

      if (permission == LocationPermission.deniedForever) {
        print('LocationService: Location permissions are permanently denied');
        throw Exception(
          'تم رفض صلاحية الموقع نهائياً. يرجى السماح بالوصول للموقع من إعدادات الجهاز.',
        );
      }

      print('LocationService: Getting current position...');

      // Get current position with timeout
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy:
            LocationAccuracy.high, // Changed to high for better accuracy
        timeLimit: const Duration(seconds: 15), // Increased timeout
      );

      print(
        'LocationService: Location obtained successfully: ${position.latitude}, ${position.longitude}',
      );
      print('LocationService: Accuracy: ${position.accuracy}m');
      print('LocationService: Timestamp: ${position.timestamp}');

      return position;
    } catch (e) {
      print('LocationService: Error getting location: $e');

      // Provide more specific error messages
      if (e.toString().contains('timeout')) {
        throw Exception(
          'انتهت مهلة الحصول على الموقع. تأكد من أنك في مكان مفتوح.',
        );
      } else if (e.toString().contains('permission')) {
        throw Exception('مشكلة في صلاحيات الموقع. يرجى التحقق من الإعدادات.');
      } else if (e.toString().contains('disabled')) {
        throw Exception('خدمات الموقع معطلة. يرجى تفعيلها من إعدادات الجهاز.');
      } else {
        throw Exception('فشل في الحصول على الموقع: ${e.toString()}');
      }
    }
  }

  static Future<bool> requestPermission() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        return permission == LocationPermission.whileInUse ||
            permission == LocationPermission.always;
      }
      return permission == LocationPermission.whileInUse ||
          permission == LocationPermission.always;
    } catch (e) {
      print('Error requesting location permission: $e');
      return false;
    }
  }

  static Future<String?> getLocationName(
    double latitude,
    double longitude,
  ) async {
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(
        latitude,
        longitude,
      );

      if (placemarks.isNotEmpty) {
        Placemark place = placemarks[0];
        return '${place.locality}, ${place.administrativeArea}';
      }

      return null;
    } catch (e) {
      print('Error getting location name: $e');
      return null;
    }
  }

  static Future<bool> requestLocationPermission() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      return permission == LocationPermission.whileInUse ||
          permission == LocationPermission.always;
    } catch (e) {
      print('Error requesting location permission: $e');
      return false;
    }
  }

  static double calculateDistance(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    return Geolocator.distanceBetween(lat1, lon1, lat2, lon2);
  }
}
