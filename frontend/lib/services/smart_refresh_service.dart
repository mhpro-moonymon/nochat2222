import 'dart:async';
import 'package:flutter/foundation.dart';
import 'api_service.dart';
import '../models/message.dart';
import '../models/user_privacy_settings.dart';

class SmartRefreshService with ChangeNotifier {
  static final SmartRefreshService _instance = SmartRefreshService._internal();
  factory SmartRefreshService() => _instance;
  SmartRefreshService._internal();

  // Timers for different types of updates
  Timer? _messagesTimer;
  Timer? _conversationsTimer;
  Timer? _typingTimer;
  Timer? _privacyTimer;
  Timer? _statusTimer;

  // State tracking
  bool _isActive = false;
  int? _currentUserId;
  String? _currentToken;

  // Last update timestamps to avoid unnecessary updates (currently unused but kept for future optimization)

  // Cached data to compare changes
  List<Message> _lastMessages = [];
  List<Map<String, dynamic>> _lastConversations = [];
  Map<int, bool> _lastTypingStates = {};
  Map<int, UserPrivacySettings> _lastPrivacySettings = {};

  // Stream controllers for efficient updates
  final StreamController<List<Message>> _messagesController =
      StreamController<List<Message>>.broadcast();
  final StreamController<List<Map<String, dynamic>>> _conversationsController =
      StreamController<List<Map<String, dynamic>>>.broadcast();
  final StreamController<Map<int, bool>> _typingController =
      StreamController<Map<int, bool>>.broadcast();
  final StreamController<Map<int, UserPrivacySettings>> _privacyController =
      StreamController<Map<int, UserPrivacySettings>>.broadcast();

  // Getters
  bool get isActive => _isActive;
  Stream<List<Message>> get messagesStream => _messagesController.stream;
  Stream<List<Map<String, dynamic>>> get conversationsStream =>
      _conversationsController.stream;
  Stream<Map<int, bool>> get typingStream => _typingController.stream;
  Stream<Map<int, UserPrivacySettings>> get privacyStream =>
      _privacyController.stream;

  void startSmartRefresh({required String token, required int userId}) {
    if (_isActive && _currentUserId == userId) {
      debugPrint('SmartRefreshService: Already active for user $userId');
      return;
    }

    _currentToken = token;
    _currentUserId = userId;
    _isActive = true;

    debugPrint('SmartRefreshService: Starting smart refresh for user $userId');

    // Start with immediate load
    _loadInitialData();

    // Set up smart polling with different intervals
    _setupSmartPolling();
  }

  void stopSmartRefresh() {
    _isActive = false;
    _currentUserId = null;
    _currentToken = null;

    _messagesTimer?.cancel();
    _conversationsTimer?.cancel();
    _typingTimer?.cancel();
    _privacyTimer?.cancel();
    _statusTimer?.cancel();

    _messagesTimer = null;
    _conversationsTimer = null;
    _typingTimer = null;
    _privacyTimer = null;
    _statusTimer = null;

    debugPrint('SmartRefreshService: Stopped smart refresh');
  }

  void _setupSmartPolling() {
    // Messages: Check every 5 seconds (less frequent)
    _messagesTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      _checkForNewMessages();
    });

    // Conversations: Check every 10 seconds (even less frequent)
    _conversationsTimer = Timer.periodic(const Duration(seconds: 10), (timer) {
      _checkForConversationUpdates();
    });

    // Typing indicators: Check every 3 seconds (more frequent for real-time feel)
    _typingTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      _checkForTypingUpdates();
    });

    // Privacy settings: Check every 15 seconds (least frequent)
    _privacyTimer = Timer.periodic(const Duration(seconds: 15), (timer) {
      _checkForPrivacyUpdates();
    });

    // Message status: Check every 8 seconds
    _statusTimer = Timer.periodic(const Duration(seconds: 8), (timer) {
      _checkForStatusUpdates();
    });
  }

  Future<void> _loadInitialData() async {
    if (!_isActive || _currentUserId == null) return;

    try {
      // Load conversations first
      await _checkForConversationUpdates();

      // Then load messages
      await _checkForNewMessages();

      debugPrint('SmartRefreshService: Initial data loaded');
    } catch (e) {
      debugPrint('SmartRefreshService: Error loading initial data: $e');
    }
  }

  Future<void> _checkForNewMessages() async {
    if (!_isActive || _currentUserId == null || _currentToken == null) return;

    try {
      final newMessages = await ApiService.instance.getNewMessages(
        _currentUserId!,
      );

      // Only update if there are actual changes
      if (_hasMessagesChanged(newMessages)) {
        _lastMessages = newMessages
            .map((data) => Message.fromJson(data))
            .toList();
        _messagesController.add(_lastMessages);
        debugPrint('SmartRefreshService: New messages detected and updated');
      }
    } catch (e) {
      debugPrint('SmartRefreshService: Error checking new messages: $e');
    }
  }

  Future<void> _checkForConversationUpdates() async {
    if (!_isActive || _currentUserId == null || _currentToken == null) return;

    try {
      final conversations = await ApiService.instance.getConversations();

      // Only update if there are actual changes
      if (_hasConversationsChanged(conversations)) {
        _lastConversations = conversations;
        _conversationsController.add(_lastConversations);
        debugPrint('SmartRefreshService: Conversations updated');
      }
    } catch (e) {
      debugPrint('SmartRefreshService: Error checking conversations: $e');
    }
  }

  Future<void> _checkForTypingUpdates() async {
    if (!_isActive || _currentUserId == null || _currentToken == null) return;

    try {
      final typingData = await ApiService.instance.getTypingIndicators(
        _currentUserId!,
      );
      final typingStates = <int, bool>{};

      for (final data in typingData) {
        final userId = data['user_id'] as int;
        final isTyping = data['is_typing'] as bool;
        typingStates[userId] = isTyping;
      }

      // Only update if there are actual changes
      if (_hasTypingChanged(typingStates)) {
        _lastTypingStates = typingStates;
        _typingController.add(_lastTypingStates);
        debugPrint('SmartRefreshService: Typing indicators updated');
      }
    } catch (e) {
      debugPrint('SmartRefreshService: Error checking typing indicators: $e');
    }
  }

  Future<void> _checkForPrivacyUpdates() async {
    if (!_isActive || _currentUserId == null || _currentToken == null) return;

    try {
      final privacyData = await ApiService.instance.getPrivacySettingsUpdates(
        _currentUserId!,
      );
      final privacySettings = <int, UserPrivacySettings>{};

      for (final data in privacyData) {
        final contactId = data['contact_id'] as int;
        final settings = UserPrivacySettings.fromJson(data['privacy_settings']);
        privacySettings[contactId] = settings;
      }

      // Only update if there are actual changes
      if (_hasPrivacyChanged(privacySettings)) {
        _lastPrivacySettings = privacySettings;
        _privacyController.add(_lastPrivacySettings);
        debugPrint('SmartRefreshService: Privacy settings updated');
      }
    } catch (e) {
      debugPrint('SmartRefreshService: Error checking privacy settings: $e');
    }
  }

  Future<void> _checkForStatusUpdates() async {
    if (!_isActive || _currentUserId == null || _currentToken == null) return;

    try {
      // Check message status updates (method may not exist in current API)
      // await ApiService.instance.getMessageStatusUpdates(_currentUserId!);
    } catch (e) {
      debugPrint('SmartRefreshService: Error checking status updates: $e');
    }
  }

  // Helper methods to detect changes
  bool _hasMessagesChanged(List<Map<String, dynamic>> newMessages) {
    if (_lastMessages.length != newMessages.length) return true;

    for (int i = 0; i < newMessages.length; i++) {
      final newMessage = Message.fromJson(newMessages[i]);
      if (i >= _lastMessages.length || _lastMessages[i].id != newMessage.id) {
        return true;
      }
    }
    return false;
  }

  bool _hasConversationsChanged(List<Map<String, dynamic>> newConversations) {
    if (_lastConversations.length != newConversations.length) return true;

    for (int i = 0; i < newConversations.length; i++) {
      final newConv = newConversations[i];
      if (i >= _lastConversations.length) return true;

      final lastConv = _lastConversations[i];
      if (lastConv['user']['id'] != newConv['user']['id']) return true;
      if (lastConv['unread_count'] != newConv['unread_count']) return true;

      // Check latest message
      final lastMessage = lastConv['latest_message'];
      final newMessage = newConv['latest_message'];
      if (lastMessage?['id'] != newMessage?['id']) return true;
    }
    return false;
  }

  bool _hasTypingChanged(Map<int, bool> newTypingStates) {
    if (_lastTypingStates.length != newTypingStates.length) return true;

    for (final entry in newTypingStates.entries) {
      if (_lastTypingStates[entry.key] != entry.value) return true;
    }
    return false;
  }

  bool _hasPrivacyChanged(Map<int, UserPrivacySettings> newPrivacySettings) {
    if (_lastPrivacySettings.length != newPrivacySettings.length) return true;

    for (final entry in newPrivacySettings.entries) {
      final lastSettings = _lastPrivacySettings[entry.key];
      if (lastSettings == null || lastSettings != entry.value) return true;
    }
    return false;
  }

  // Manual refresh methods
  Future<void> refreshMessages() async {
    await _checkForNewMessages();
  }

  Future<void> refreshConversations() async {
    await _checkForConversationUpdates();
  }

  Future<void> refreshAll() async {
    await _loadInitialData();
  }

  @override
  void dispose() {
    stopSmartRefresh();
    _messagesController.close();
    _conversationsController.close();
    _typingController.close();
    _privacyController.close();
    super.dispose();
  }
}
