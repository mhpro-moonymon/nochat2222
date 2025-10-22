import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/message.dart';
import '../models/user_privacy_settings.dart';
import '../services/api_service.dart';
import '../services/websocket_service.dart';

class ChatProvider with ChangeNotifier {
  final ApiService _apiService = ApiService.instance;
  final WebSocketService _webSocketService = WebSocketService();
  List<Message> _messages = [];
  List<Map<String, dynamic>> _conversations = [];
  bool _isLoading = false;
  String? _error;
  int? _currentChatUserId;
  String _connectionStatus = 'disconnected';
  Map<int, UserPrivacySettings> _privacySettings = {};

  // Stream for real-time message updates
  final StreamController<List<Message>> _messagesStreamController =
      StreamController<List<Message>>.broadcast();
  Stream<List<Message>> get messagesStream => _messagesStreamController.stream;
  Stream<Message> get realTimeMessageStream => _webSocketService.messageStream;
  Stream<String> get connectionStatusStream => _webSocketService.statusStream;

  List<Message> get messages => _messages;
  List<Map<String, dynamic>> get conversations => _conversations;
  bool get isLoading => _isLoading;
  String? get error => _error;
  int? get currentChatUserId => _currentChatUserId;
  String get connectionStatus => _connectionStatus;
  UserPrivacySettings? getPrivacySettings(int contactId) =>
      _privacySettings[contactId];

  // Get current user ID from AuthProvider
  int? get currentUserId => _apiService.currentUser?.id;

  Future<void> connectWebSocket({
    required String token,
    required int userId,
  }) async {
    await _webSocketService.connect(token: token, userId: userId);

    // Listen to real-time messages
    _webSocketService.messageStream.listen((message) {
      // Add new message to the list
      _messages.add(message);
      _messagesStreamController.add(_messages);

      // Update conversations list with the new message
      _updateConversationsWithNewMessage(message);

      notifyListeners();
    });

    // Listen to connection status
    _webSocketService.statusStream.listen((status) {
      _connectionStatus = status;
      notifyListeners();
    });
  }

  Future<void> disconnectWebSocket() async {
    await _webSocketService.disconnect();
  }

  Future<void> loadConversations() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _conversations = await _apiService.getConversations();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadConversation(int userId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _messages = await _apiService.getConversation(userId);
    } catch (e) {
      _error = e.toString();
      // Check if it's a blocked user error
      if (e.toString().contains(
        'Cannot access conversation with blocked user',
      )) {
        _error = 'blocked_user';
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadConversationSilently(int userId) async {
    // Silent loading without triggering UI rebuild
    try {
      _messages = await _apiService.getConversation(userId);
      // Emit to stream for real-time updates
      _messagesStreamController.add(_messages);
      // Don't call notifyListeners() to avoid UI rebuild
    } catch (e) {
      _error = e.toString();
      // Check if it's a blocked user error
      if (e.toString().contains(
        'Cannot access conversation with blocked user',
      )) {
        _error = 'blocked_user';
      }
      // Only notify on error
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _messagesStreamController.close();
    super.dispose();
  }

  Future<bool> sendMessage(int receiverId, String messageText) async {
    try {
      // Try WebSocket first, fallback to HTTP
      await _webSocketService.sendMessage(receiverId, messageText);

      // If WebSocket fails, it will automatically fallback to HTTP
      // The message will be added to the list when received via WebSocket
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<void> markConversationAsRead(int userId) async {
    try {
      await _apiService.markConversationAsRead(userId);
      // Update local conversation data
      loadConversations();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  void clearMessages() {
    _messages.clear();
    _currentChatUserId = null;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  int getUnreadCount() {
    return _conversations.fold(0, (total, conversation) {
      return total + (conversation['unread_count'] as int? ?? 0);
    });
  }

  // Privacy Settings
  Future<void> loadPrivacySettings(int contactId) async {
    print('ChatProvider: Loading privacy settings for contact $contactId');

    try {
      print('ChatProvider: Fetching settings from API for contact $contactId');
      final settingsData = await _apiService.getPrivacySettings(contactId);
      _privacySettings[contactId] = UserPrivacySettings.fromJson(settingsData);
      print(
        'ChatProvider: Settings loaded and cached for contact $contactId: ${_privacySettings[contactId]}',
      );
      notifyListeners();
    } catch (e) {
      print(
        'ChatProvider: Error loading privacy settings for contact $contactId: $e',
      );
      _error = e.toString();
      notifyListeners();
    }
  }

  Future<void> reloadPrivacySettings(int contactId) async {
    print('ChatProvider: Reloading privacy settings for contact $contactId');
    try {
      final settingsData = await _apiService.getPrivacySettings(contactId);
      print('ChatProvider: Raw settings data from API: $settingsData');
      final privacySettings = UserPrivacySettings.fromJson(settingsData);
      print('ChatProvider: Parsed privacy settings: $privacySettings');
      _privacySettings[contactId] = privacySettings;
      print(
        'ChatProvider: Settings reloaded and cached for contact $contactId: ${_privacySettings[contactId]}',
      );
      notifyListeners();
    } catch (e) {
      print(
        'ChatProvider: Error reloading privacy settings for contact $contactId: $e',
      );
      _error = e.toString();
      notifyListeners();
    }
  }

  Future<void> updateMyPrivacySettings(
    int contactId,
    Map<String, dynamic> settings,
  ) async {
    print(
      'ChatProvider: Updating my privacy settings for contact $contactId with settings: $settings',
    );
    try {
      final settingsData = await _apiService.updateMyPrivacySettings(
        contactId,
        settings,
      );
      _privacySettings[contactId] = UserPrivacySettings.fromJson(settingsData);
      print(
        'ChatProvider: My settings updated and cached for contact $contactId: ${_privacySettings[contactId]}',
      );
      notifyListeners();
    } catch (e) {
      print(
        'ChatProvider: Error updating my privacy settings for contact $contactId: $e',
      );
      _error = e.toString();
      notifyListeners();
    }
  }

  // Message Status
  Future<void> markMessagesAsRead(int senderId) async {
    try {
      await _apiService.markMessagesAsRead(senderId);
      // Update local messages status
      for (int i = 0; i < _messages.length; i++) {
        if (_messages[i].senderId == senderId &&
            _messages[i].status == 'delivered') {
          _messages[i] = _messages[i].copyWith(status: 'read');
        }
      }
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>> getMessageStatus(int contactId) async {
    try {
      return await _apiService.getMessageStatus(contactId);
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  // Mark messages as delivered (when user opens the app)
  Future<void> markMessagesAsDelivered(int senderId) async {
    try {
      await _apiService.markMessagesAsDelivered(senderId);
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  // Update conversations list with new message
  void _updateConversationsWithNewMessage(Message message) {
    final currentUserId = _apiService.currentUser?.id;
    if (currentUserId == null) {
      print(
        'ChatProvider: Cannot update conversations - currentUserId is null',
      );
      return;
    }

    print(
      'ChatProvider: Updating conversations with new message from ${message.senderId} to ${message.receiverId}',
    );
    print('ChatProvider: Current user ID: $currentUserId');

    // Determine the other user ID
    final otherUserId = message.senderId == currentUserId
        ? message.receiverId
        : message.senderId;

    print('ChatProvider: Other user ID: $otherUserId');

    // Find existing conversation
    final existingConversationIndex = _conversations.indexWhere(
      (conversation) => conversation['user']['id'] == otherUserId,
    );

    print(
      'ChatProvider: Existing conversation index: $existingConversationIndex',
    );

    if (existingConversationIndex != -1) {
      // Update existing conversation
      _conversations[existingConversationIndex]['latest_message'] = message;

      // Update unread count if message is received (not sent by current user)
      if (message.senderId != currentUserId) {
        final currentUnreadCount =
            _conversations[existingConversationIndex]['unread_count'] ?? 0;
        _conversations[existingConversationIndex]['unread_count'] =
            currentUnreadCount + 1;
        print(
          'ChatProvider: Updated unread count to ${currentUnreadCount + 1}',
        );
      }

      // Move conversation to top
      final updatedConversation = _conversations.removeAt(
        existingConversationIndex,
      );
      _conversations.insert(0, updatedConversation);
      print('ChatProvider: Moved existing conversation to top');
    } else {
      // Create new conversation entry
      final otherUser = message.senderId == currentUserId
          ? message.receiver
          : message.sender;

      if (otherUser == null) {
        print(
          'ChatProvider: Cannot create new conversation - otherUser is null',
        );
        return;
      }

      final newConversation = {
        'user': otherUser,
        'latest_message': message,
        'unread_count': message.senderId != currentUserId ? 1 : 0,
      };

      _conversations.insert(0, newConversation);
      print('ChatProvider: Created new conversation entry');
    }

    print('ChatProvider: Total conversations: ${_conversations.length}');
  }
}
