import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import '../providers/riverpod/providers.dart';

class LocationDebugWidget extends ConsumerStatefulWidget {
  const LocationDebugWidget({Key? key}) : super(key: key);

  @override
  ConsumerState<LocationDebugWidget> createState() =>
      _LocationDebugWidgetState();
}

class _LocationDebugWidgetState extends ConsumerState<LocationDebugWidget> {
  bool _isExpanded = false;
  String _debugInfo = '';
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    final locationState = ref.watch(locationProvider);

    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.black87,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header
          InkWell(
            onTap: () {
              setState(() {
                _isExpanded = !_isExpanded;
              });
            },
            child: Container(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Icon(
                    _isExpanded ? Icons.expand_less : Icons.expand_more,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.location_on, color: Colors.white),
                  const SizedBox(width: 8),
                  const Text(
                    'معلومات الموقع',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  if (locationState.error != null)
                    const Icon(Icons.error, color: Colors.red)
                  else if (locationState.currentPosition != null)
                    const Icon(Icons.check_circle, color: Colors.green)
                  else
                    const Icon(Icons.help_outline, color: Colors.orange),
                ],
              ),
            ),
          ),

          // Expanded content
          if (_isExpanded) ...[
            const Divider(color: Colors.grey),
            Container(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Current status
                  _buildStatusRow('الحالة', _getStatusText(locationState)),
                  const SizedBox(height: 8),

                  // Current position
                  if (locationState.currentPosition != null) ...[
                    _buildStatusRow(
                      'الموقع الحالي',
                      '${locationState.currentPosition!.latitude.toStringAsFixed(6)}, ${locationState.currentPosition!.longitude.toStringAsFixed(6)}',
                    ),
                    const SizedBox(height: 8),
                    _buildStatusRow(
                      'الدقة',
                      '${locationState.currentPosition!.accuracy.toStringAsFixed(1)} متر',
                    ),
                    const SizedBox(height: 8),
                    _buildStatusRow(
                      'الوقت',
                      _formatDateTime(locationState.currentPosition!.timestamp),
                    ),
                    const SizedBox(height: 8),
                  ],

                  // Error message
                  if (locationState.error != null) ...[
                    _buildStatusRow(
                      'الخطأ',
                      locationState.error!,
                      isError: true,
                    ),
                    const SizedBox(height: 8),
                  ],

                  // Debug info
                  if (_debugInfo.isNotEmpty) ...[
                    _buildStatusRow('معلومات التشخيص', _debugInfo),
                    const SizedBox(height: 8),
                  ],

                  // Action buttons
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _isLoading ? null : _checkLocationStatus,
                          icon: _isLoading
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.refresh),
                          label: const Text('فحص الموقع'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _isLoading ? null : _requestLocation,
                          icon: const Icon(Icons.my_location),
                          label: const Text('طلب الموقع'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatusRow(String label, String value, {bool isError = false}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 100,
          child: Text(
            '$label:',
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              color: isError ? Colors.red : Colors.white,
              fontSize: 12,
              fontWeight: isError ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
      ],
    );
  }

  String _getStatusText(dynamic locationState) {
    if (locationState.isLoading) {
      return 'جاري التحميل...';
    } else if (locationState.error != null) {
      return 'خطأ';
    } else if (locationState.currentPosition != null) {
      return 'متاح';
    } else {
      return 'غير متاح';
    }
  }

  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _checkLocationStatus() async {
    setState(() {
      _isLoading = true;
      _debugInfo = '';
    });

    try {
      String info = '';

      // Check if location services are enabled
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      info += 'خدمات الموقع: ${serviceEnabled ? "مفعلة" : "معطلة"}\n';

      // Check permissions
      LocationPermission permission = await Geolocator.checkPermission();
      String permissionText = '';
      switch (permission) {
        case LocationPermission.denied:
          permissionText = 'مرفوض';
          break;
        case LocationPermission.deniedForever:
          permissionText = 'مرفوض نهائياً';
          break;
        case LocationPermission.whileInUse:
          permissionText = 'أثناء الاستخدام';
          break;
        case LocationPermission.always:
          permissionText = 'دائماً';
          break;
        case LocationPermission.unableToDetermine:
          permissionText = 'غير محدد';
          break;
      }
      info += 'الصلاحية: $permissionText\n';

      // Check if we can request permission (this method doesn't exist in current version)
      // bool canRequest = await Geolocator.shouldShowRequestRationale();
      // info += 'يمكن طلب الصلاحية: ${canRequest ? "نعم" : "لا"}\n';

      setState(() {
        _debugInfo = info;
      });
    } catch (e) {
      setState(() {
        _debugInfo = 'خطأ في الفحص: $e';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _requestLocation() async {
    setState(() {
      _isLoading = true;
      _debugInfo = '';
    });

    try {
      await ref.read(locationProvider.notifier).getCurrentLocation();
      setState(() {
        _debugInfo = 'تم طلب الموقع بنجاح';
      });
    } catch (e) {
      setState(() {
        _debugInfo = 'خطأ في طلب الموقع: $e';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }
}
