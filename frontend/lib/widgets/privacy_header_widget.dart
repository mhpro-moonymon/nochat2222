import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/user.dart';
import '../models/user_privacy_settings.dart';
import '../providers/riverpod/providers.dart';
import '../services/api_service.dart';

class PrivacyHeaderWidget extends ConsumerStatefulWidget {
  final User user;

  const PrivacyHeaderWidget({Key? key, required this.user}) : super(key: key);

  @override
  ConsumerState<PrivacyHeaderWidget> createState() =>
      _PrivacyHeaderWidgetState();
}

class _PrivacyHeaderWidgetState extends ConsumerState<PrivacyHeaderWidget> {
  UserPrivacySettings? _myPrivacySettings;
  UserPrivacySettings? _theirPrivacySettings;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadPrivacySettings();
  }

  Future<void> _loadPrivacySettings() async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final chatNotifier = ref.read(chatProvider.notifier);

      // Load my privacy settings (what I grant to them)
      await chatNotifier.loadPrivacySettings(widget.user.id);
      _myPrivacySettings = chatNotifier.getPrivacySettings(widget.user.id);

      print(
        'PrivacyHeaderWidget: Loaded _myPrivacySettings: $_myPrivacySettings',
      );
      print(
        'PrivacyHeaderWidget: grantPrivateImages: ${_myPrivacySettings?.grantPrivateImages}',
      );

      // Load their privacy settings (what they grant to me)
      final theirSettingsData = await ApiService.instance
          .getTheirPrivacySettings(widget.user.id);
      _theirPrivacySettings = UserPrivacySettings.fromJson(theirSettingsData);

      print(
        'PrivacyHeaderWidget: Loaded _theirPrivacySettings: $_theirPrivacySettings',
      );
    } catch (e) {
      print('Error loading privacy settings: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _updateMyPrivacySetting(String field, bool value) async {
    try {
      final chatNotifier = ref.read(chatProvider.notifier);

      // Get current settings and update only the specific field
      final currentSettings =
          _myPrivacySettings ??
          UserPrivacySettings(
            id: 0,
            userId: 0,
            contactId: widget.user.id,
            grantOnlineStatus: true,
            grantReadReceipts: false,
            grantDeliveryReceipts: false,
            grantPrivateImages: false,
            receiveOnlineStatus: true,
            receiveReadReceipts: false,
            receiveDeliveryReceipts: false,
            receivePrivateImages: false,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          );

      final updateData = {
        'grant_online_status': currentSettings.grantOnlineStatus,
        'grant_read_receipts': currentSettings.grantReadReceipts,
        'grant_delivery_receipts': currentSettings.grantDeliveryReceipts,
        'grant_private_images': currentSettings.grantPrivateImages,
      };

      // Update the specific field
      updateData[field] = value;

      print(
        'PrivacyHeaderWidget: Updating $field to $value for user ${widget.user.id}',
      );
      print('PrivacyHeaderWidget: Update data: $updateData');
      print(
        'PrivacyHeaderWidget: Before update - _myPrivacySettings: $_myPrivacySettings',
      );

      // Use the new real-time privacy settings update method
      await chatNotifier.updatePrivacySettings(widget.user.id, updateData);

      // Reload settings to get updated data
      await _loadPrivacySettings();

      print(
        'PrivacyHeaderWidget: After reload - _myPrivacySettings: $_myPrivacySettings',
      );
    } catch (e) {
      print('Error updating privacy setting: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error updating privacy setting: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (context, ref, child) {
        // Listen to privacy settings updates
        ref.listen(privacySettingsUpdatesProvider, (previous, next) {
          print('PrivacyHeaderWidget: Privacy settings updates changed: $next');
          if (mounted) {
            setState(() {});
          }
        });

        // Update my privacy settings from provider state
        final chatState = ref.watch(chatProvider);
        _myPrivacySettings = chatState.privacySettings[widget.user.id];

        print(
          'PrivacyHeaderWidget: build - chatState.privacySettings: ${chatState.privacySettings}',
        );
        print(
          'PrivacyHeaderWidget: build - _myPrivacySettings: $_myPrivacySettings',
        );
        print(
          'PrivacyHeaderWidget: build - grantPrivateImages: ${_myPrivacySettings?.grantPrivateImages}',
        );

        return PopupMenuButton<String>(
          onOpened: () {
            // Use Future.microtask to avoid modifying provider during widget build
            Future.microtask(() async {
              await _loadPrivacySettings();
            });
          },
          icon: const Icon(Icons.privacy_tip_outlined),
          tooltip: 'Privacy Settings',
          itemBuilder: (BuildContext context) => [
            // My Privacy Settings (Editable)
            PopupMenuItem<String>(
              enabled: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'My Privacy Settings',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(height: 8),
                  StatefulBuilder(
                    builder: (context, setState) {
                      return Column(
                        children: [
                          SwitchListTile(
                            title: const Text('Online Status'),
                            subtitle: const Text('Show my online status'),
                            value:
                                _myPrivacySettings?.grantOnlineStatus ?? true,
                            onChanged: (value) async {
                              await _updateMyPrivacySetting(
                                'grant_online_status',
                                value,
                              );
                              setState(() {});
                            },
                            contentPadding: EdgeInsets.zero,
                          ),
                          SwitchListTile(
                            title: const Text('Read Receipts'),
                            subtitle: const Text('Show read receipts'),
                            value:
                                _myPrivacySettings?.grantReadReceipts ??
                                false, // قراءة الرسالة مطفئ افتراضياً
                            onChanged: (value) async {
                              await _updateMyPrivacySetting(
                                'grant_read_receipts',
                                value,
                              );
                              setState(() {});
                            },
                            contentPadding: EdgeInsets.zero,
                          ),
                          SwitchListTile(
                            title: const Text('Delivery Receipts'),
                            subtitle: const Text('Show delivery receipts'),
                            value:
                                _myPrivacySettings?.grantDeliveryReceipts ??
                                false, // استلام الرسالة مطفئ افتراضياً
                            onChanged: (value) async {
                              await _updateMyPrivacySetting(
                                'grant_delivery_receipts',
                                value,
                              );
                              setState(() {});
                            },
                            contentPadding: EdgeInsets.zero,
                          ),
                          SwitchListTile(
                            title: const Text('Private Images'),
                            subtitle: const Text('Show my private images'),
                            value:
                                _myPrivacySettings?.grantPrivateImages ??
                                false, // الصور الخاصة مطفئ افتراضياً
                            onChanged: (value) async {
                              print(
                                'PrivacyHeaderWidget: Private Images switch changed to: $value',
                              );
                              print(
                                'PrivacyHeaderWidget: Current _myPrivacySettings: $_myPrivacySettings',
                              );
                              await _updateMyPrivacySetting(
                                'grant_private_images',
                                value,
                              );
                              setState(() {});
                            },
                            contentPadding: EdgeInsets.zero,
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),

            const PopupMenuDivider(),

            // Their Privacy Settings (Read-only)
            PopupMenuItem<String>(
              enabled: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Their Privacy Settings',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(height: 8),
                  Column(
                    children: [
                      ListTile(
                        title: const Text('Online Status'),
                        subtitle: const Text('They show their online status'),
                        trailing: Icon(
                          _theirPrivacySettings?.receiveOnlineStatus == true
                              ? Icons.check_circle
                              : Icons.cancel,
                          color:
                              _theirPrivacySettings?.receiveOnlineStatus == true
                              ? Colors.green
                              : Colors.red,
                        ),
                        contentPadding: EdgeInsets.zero,
                      ),
                      ListTile(
                        title: const Text('Read Receipts'),
                        subtitle: const Text('They show read receipts'),
                        trailing: Icon(
                          _theirPrivacySettings?.receiveReadReceipts == true
                              ? Icons.check_circle
                              : Icons.cancel,
                          color:
                              _theirPrivacySettings?.receiveReadReceipts == true
                              ? Colors.green
                              : Colors.red,
                        ),
                        contentPadding: EdgeInsets.zero,
                      ),
                      ListTile(
                        title: const Text('Delivery Receipts'),
                        subtitle: const Text('They show delivery receipts'),
                        trailing: Icon(
                          _theirPrivacySettings?.receiveDeliveryReceipts == true
                              ? Icons.check_circle
                              : Icons.cancel,
                          color:
                              _theirPrivacySettings?.receiveDeliveryReceipts ==
                                  true
                              ? Colors.green
                              : Colors.red,
                        ),
                        contentPadding: EdgeInsets.zero,
                      ),
                      ListTile(
                        title: const Text('Private Images'),
                        subtitle: const Text('They show their private images'),
                        trailing: Icon(
                          _theirPrivacySettings?.receivePrivateImages == true
                              ? Icons.check_circle
                              : Icons.cancel,
                          color:
                              _theirPrivacySettings?.receivePrivateImages ==
                                  true
                              ? Colors.green
                              : Colors.red,
                        ),
                        contentPadding: EdgeInsets.zero,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
