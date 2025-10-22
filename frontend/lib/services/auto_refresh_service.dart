import 'dart:async';
import 'package:flutter/foundation.dart';
import 'notification_service.dart';
import '../providers/location_provider.dart';
import '../providers/chat_provider.dart';
import '../providers/auth_provider.dart';
import '../models/user.dart';

class AutoRefreshService {
  static final AutoRefreshService _instance = AutoRefreshService._internal();
  factory AutoRefreshService() => _instance;
  AutoRefreshService._internal();

  Timer? _refreshTimer;
  final NotificationService _notificationService = NotificationService();

  // Previous data for comparison
  List<User> _previousUsers = [];
  List<Map<String, dynamic>> _previousConversations = [];
  User? _currentUser;

  void startAutoRefresh({
    required LocationProvider locationProvider,
    required ChatProvider chatProvider,
    required AuthProvider authProvider,
  }) {
    // Stop any existing timer
    stopAutoRefresh();

    // Start new timer - refresh every 60 seconds (reduced frequency)
    _refreshTimer = Timer.periodic(const Duration(seconds: 60), (timer) {
      _performAutoRefresh(
        locationProvider: locationProvider,
        chatProvider: chatProvider,
        authProvider: authProvider,
      );
    });

    debugPrint('Auto refresh started - checking every 60 seconds');
  }

  void stopAutoRefresh() {
    _refreshTimer?.cancel();
    _refreshTimer = null;
    debugPrint('Auto refresh stopped');
  }

  Future<void> _performAutoRefresh({
    required LocationProvider locationProvider,
    required ChatProvider chatProvider,
    required AuthProvider authProvider,
  }) async {
    try {
      // Update current user
      _currentUser = authProvider.currentUser;

      // Refresh conversations
      await chatProvider.loadConversations();

      // Check for new messages
      await _checkForNewMessages(chatProvider);

      // Refresh nearby users
      await locationProvider.loadNearbyUsers();

      // Check for nearby users
      await _checkForNearbyUsers(locationProvider);
    } catch (e) {
      debugPrint('Auto refresh error: $e');
    }
  }

  Future<void> _checkForNewMessages(ChatProvider chatProvider) async {
    final currentConversations = chatProvider.conversations;

    // Compare with previous conversations
    if (_previousConversations.isNotEmpty) {
      for (final conversation in currentConversations) {
        final previousConversation = _previousConversations.firstWhere(
          (prev) => prev['user']['id'] == conversation['user']['id'],
          orElse: () => {'unread_count': 0},
        );

        final previousUnreadCount =
            previousConversation['unread_count'] as int? ?? 0;
        final currentUnreadCount = conversation['unread_count'] as int? ?? 0;

        // If there are new unread messages
        if (currentUnreadCount > previousUnreadCount) {
          final senderName =
              conversation['user']['nickname'] ??
              conversation['user']['name'] ??
              'مستخدم مجهول';
          final lastMessage =
              conversation['last_message'] as String? ?? 'رسالة جديدة';

          await _notificationService.showNewMessageNotification(
            senderName: senderName,
            message: lastMessage,
          );
        }
      }
    }

    _previousConversations = List.from(currentConversations);
  }

  Future<void> _checkForNearbyUsers(LocationProvider locationProvider) async {
    final currentUsers = locationProvider.nearbyUsers;

    // Compare with previous users
    if (_previousUsers.isNotEmpty && _currentUser != null) {
      for (final user in currentUsers) {
        // Skip current user
        if (user.id == _currentUser!.id) continue;

        // Check if this is a new user nearby
        final wasUserNearby = _previousUsers.any(
          (prevUser) => prevUser.id == user.id,
        );

        if (!wasUserNearby && user.isOnline) {
          final distance = locationProvider.getDistanceToUser(user);
          if (distance != null && distance < 5000) {
            // Within 5km
            final userName = user.nickname ?? user.name ?? 'مستخدم مجهول';

            await _notificationService.showUserNearbyNotification(
              userName: userName,
              distance: distance,
            );
          }
        }
      }
    }

    _previousUsers = List.from(currentUsers);
  }

  // Manual refresh methods
  Future<void> refreshAll({
    required LocationProvider locationProvider,
    required ChatProvider chatProvider,
    required AuthProvider authProvider,
  }) async {
    await _performAutoRefresh(
      locationProvider: locationProvider,
      chatProvider: chatProvider,
      authProvider: authProvider,
    );
  }

  // Get refresh status
  bool get isActive => _refreshTimer?.isActive ?? false;
}
