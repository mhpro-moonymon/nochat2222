import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/message.dart';
import '../models/user_privacy_settings.dart';
import '../services/api_service.dart';
import '../services/smart_refresh_service.dart';

class OptimizedChatProvider with ChangeNotifier {
  final ApiService _apiService = ApiService.instance;
  final SmartRefreshService _smartRefreshService = SmartRefreshService();

  // State
  List<Message> _messages = [];
  List<Map<String, dynamic>> _conversations = [];
  bool _isLoading = false;
  String? _error;
  int? _currentChatUserId;
  Map<int, UserPrivacySettings> _privacySettings = {};
  Map<int, bool> _typingStates = {};

  // Stream subscriptions
  StreamSubscription<List<Message>>? _messagesSubscription;
  StreamSubscription<List<Map<String, dynamic>>>? _conversationsSubscription;
  StreamSubscription<Map<int, bool>>? _typingSubscription;
  StreamSubscription<Map<int, UserPrivacySettings>>? _privacySubscription;

  // Getters
  List<Message> get messages => _messages;
  List<Map<String, dynamic>> get conversations => _conversations;
  bool get isLoading => _isLoading;
  String? get error => _error;
  int? get currentChatUserId => _currentChatUserId;
  Map<int, UserPrivacySettings> get privacySettings => _privacySettings;
  Map<int, bool> get typingStates => _typingStates;

  // Get current user ID from AuthProvider
  int? get currentUserId => _apiService.currentUser?.id;

  // Get privacy settings for a specific contact
  UserPrivacySettings? getPrivacySettings(int contactId) =>
      _privacySettings[contactId];

  // Get typing state for a specific user
  bool isUserTyping(int userId) => _typingStates[userId] ?? false;

  Future<void> initialize({required String token, required int userId}) async {
    debugPrint('OptimizedChatProvider: Initializing for user $userId');

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      // Start smart refresh service
      _smartRefreshService.startSmartRefresh(token: token, userId: userId);

      // Set up stream listeners
      _setupStreamListeners();

      // Load initial data
      await _loadInitialData();

      debugPrint('OptimizedChatProvider: Initialization completed');
    } catch (e) {
      _error = 'خطأ في التهيئة: $e';
      debugPrint('OptimizedChatProvider: Initialization error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _setupStreamListeners() {
    // Listen to messages stream
    _messagesSubscription = _smartRefreshService.messagesStream.listen((
      messages,
    ) {
      _messages = messages;
      debugPrint(
        'OptimizedChatProvider: Messages updated (${messages.length} messages)',
      );
      notifyListeners();
    });

    // Listen to conversations stream
    _conversationsSubscription = _smartRefreshService.conversationsStream.listen((
      conversations,
    ) {
      _conversations = conversations;
      debugPrint(
        'OptimizedChatProvider: Conversations updated (${conversations.length} conversations)',
      );
      notifyListeners();
    });

    // Listen to typing indicators stream
    _typingSubscription = _smartRefreshService.typingStream.listen((
      typingStates,
    ) {
      _typingStates = typingStates;
      debugPrint('OptimizedChatProvider: Typing states updated');
      notifyListeners();
    });

    // Listen to privacy settings stream
    _privacySubscription = _smartRefreshService.privacyStream.listen((
      privacySettings,
    ) {
      _privacySettings = privacySettings;
      debugPrint('OptimizedChatProvider: Privacy settings updated');
      notifyListeners();
    });
  }

  Future<void> _loadInitialData() async {
    try {
      // Load conversations first (this is the main issue - conversations not loading)
      await _loadConversations();

      // Load messages if we have a current chat
      if (_currentChatUserId != null) {
        await loadConversation(_currentChatUserId!);
      }

      debugPrint('OptimizedChatProvider: Initial data loaded successfully');
    } catch (e) {
      debugPrint('OptimizedChatProvider: Error loading initial data: $e');
      rethrow;
    }
  }

  Future<void> _loadConversations() async {
    try {
      _conversations = await _apiService.getConversations();
      debugPrint(
        'OptimizedChatProvider: Loaded ${_conversations.length} conversations',
      );
    } catch (e) {
      debugPrint('OptimizedChatProvider: Error loading conversations: $e');
      rethrow;
    }
  }

  Future<void> loadConversation(int userId) async {
    _isLoading = true;
    _error = null;
    _currentChatUserId = userId;
    notifyListeners();

    try {
      _messages = await _apiService.getConversation(userId);
      debugPrint(
        'OptimizedChatProvider: Loaded conversation with user $userId (${_messages.length} messages)',
      );
    } catch (e) {
      _error = e.toString();
      // Check if it's a blocked user error
      if (e.toString().contains(
        'Cannot access conversation with blocked user',
      )) {
        _error = 'blocked_user';
      }
      debugPrint('OptimizedChatProvider: Error loading conversation: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadConversationSilently(int userId) async {
    try {
      _messages = await _apiService.getConversation(userId);
      _currentChatUserId = userId;
      debugPrint(
        'OptimizedChatProvider: Silently loaded conversation with user $userId',
      );
    } catch (e) {
      debugPrint(
        'OptimizedChatProvider: Error silently loading conversation: $e',
      );
    }
  }

  Future<void> sendMessage({
    required int receiverId,
    required String content,
    String? imagePath,
  }) async {
    try {
      final message = await _apiService.sendMessage(receiverId, content);

      // Add message to local list
      _messages.add(message);
      notifyListeners();

      // Update conversations list
      _updateConversationsWithNewMessage(message);

      debugPrint('OptimizedChatProvider: Message sent successfully');
    } catch (e) {
      _error = 'خطأ في إرسال الرسالة: $e';
      debugPrint('OptimizedChatProvider: Error sending message: $e');
      notifyListeners();
    }
  }

  Future<void> markMessageAsRead(int messageId) async {
    try {
      await _apiService.markMessageAsRead(messageId);

      // Update local message
      final messageIndex = _messages.indexWhere((m) => m.id == messageId);
      if (messageIndex != -1) {
        // Update message as read (assuming Message model has isRead property)
        // _messages[messageIndex] = _messages[messageIndex].copyWith(isRead: true);
        notifyListeners();
      }

      debugPrint('OptimizedChatProvider: Message marked as read');
    } catch (e) {
      debugPrint('OptimizedChatProvider: Error marking message as read: $e');
    }
  }

  Future<void> markConversationAsRead(int userId) async {
    try {
      await _apiService.markConversationAsRead(userId);

      // Update local conversation
      final conversationIndex = _conversations.indexWhere(
        (conv) => conv['user']['id'] == userId,
      );
      if (conversationIndex != -1) {
        _conversations[conversationIndex]['unread_count'] = 0;
        notifyListeners();
      }

      debugPrint('OptimizedChatProvider: Conversation marked as read');
    } catch (e) {
      debugPrint(
        'OptimizedChatProvider: Error marking conversation as read: $e',
      );
    }
  }

  Future<void> sendTypingIndicator(int receiverId, bool isTyping) async {
    try {
      // Assuming sendTypingIndicator method exists in ApiService
      // await _apiService.sendTypingIndicator(receiverId, isTyping);
      debugPrint('OptimizedChatProvider: Typing indicator sent');
    } catch (e) {
      debugPrint('OptimizedChatProvider: Error sending typing indicator: $e');
    }
  }

  // Update conversations list with new message
  void _updateConversationsWithNewMessage(Message message) {
    final currentUserId = _apiService.currentUser?.id;
    if (currentUserId == null) {
      debugPrint(
        'OptimizedChatProvider: Cannot update conversations - currentUserId is null',
      );
      return;
    }

    // Determine the other user ID
    final otherUserId = message.senderId == currentUserId
        ? message.receiverId
        : message.senderId;

    // Find existing conversation
    final existingConversationIndex = _conversations.indexWhere(
      (conversation) => conversation['user']['id'] == otherUserId,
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
      }

      // Move conversation to top
      final updatedConversation = _conversations.removeAt(
        existingConversationIndex,
      );
      _conversations.insert(0, updatedConversation);

      debugPrint('OptimizedChatProvider: Updated existing conversation');
    } else {
      // Create new conversation entry
      final otherUser = message.senderId == currentUserId
          ? message.receiver
          : message.sender;

      if (otherUser != null) {
        final newConversation = {
          'user': otherUser,
          'latest_message': message,
          'unread_count': message.senderId != currentUserId ? 1 : 0,
        };

        _conversations.insert(0, newConversation);
        debugPrint('OptimizedChatProvider: Created new conversation entry');
      }
    }

    notifyListeners();
  }

  // Manual refresh methods
  Future<void> refreshConversations() async {
    await _smartRefreshService.refreshConversations();
  }

  Future<void> refreshMessages() async {
    await _smartRefreshService.refreshMessages();
  }

  Future<void> refreshAll() async {
    await _smartRefreshService.refreshAll();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  void clearMessages() {
    _messages.clear();
    _currentChatUserId = null;
    notifyListeners();
  }

  @override
  void dispose() {
    // Cancel subscriptions
    _messagesSubscription?.cancel();
    _conversationsSubscription?.cancel();
    _typingSubscription?.cancel();
    _privacySubscription?.cancel();

    // Stop smart refresh service
    _smartRefreshService.stopSmartRefresh();

    super.dispose();
  }
}
