import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/message.dart';
import '../../models/user_privacy_settings.dart';
import '../../models/typing_indicator.dart';
import '../../models/privacy_settings_update.dart';
import '../../services/api_service.dart';
import '../../services/websocket_service.dart';
import 'auth_provider.dart';

// Provider for WebSocketService
final webSocketServiceProvider = Provider<WebSocketService>((ref) {
  return WebSocketService();
});

// Chat State class
class ChatState {
  final List<Message> messages;
  final List<Map<String, dynamic>> conversations;
  final bool isLoading;
  final String? error;
  final int? currentChatUserId;
  final int? currentUserId;
  final String connectionStatus;
  final Map<int, UserPrivacySettings> privacySettings;
  final Map<int, TypingIndicator> typingIndicators;
  final Map<int, PrivacySettingsUpdate> privacySettingsUpdates;

  const ChatState({
    this.messages = const [],
    this.conversations = const [],
    this.isLoading = false,
    this.error,
    this.currentChatUserId,
    this.currentUserId,
    this.connectionStatus = 'disconnected',
    this.privacySettings = const {},
    this.typingIndicators = const {},
    this.privacySettingsUpdates = const {},
  });

  ChatState copyWith({
    List<Message>? messages,
    List<Map<String, dynamic>>? conversations,
    bool? isLoading,
    String? error,
    int? currentChatUserId,
    int? currentUserId,
    String? connectionStatus,
    Map<int, UserPrivacySettings>? privacySettings,
    Map<int, TypingIndicator>? typingIndicators,
    Map<int, PrivacySettingsUpdate>? privacySettingsUpdates,
  }) {
    return ChatState(
      messages: messages ?? this.messages,
      conversations: conversations ?? this.conversations,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
      currentChatUserId: currentChatUserId ?? this.currentChatUserId,
      currentUserId: currentUserId ?? this.currentUserId,
      connectionStatus: connectionStatus ?? this.connectionStatus,
      privacySettings: privacySettings ?? this.privacySettings,
      typingIndicators: typingIndicators ?? this.typingIndicators,
      privacySettingsUpdates:
          privacySettingsUpdates ?? this.privacySettingsUpdates,
    );
  }
}

// Chat Notifier
class ChatNotifier extends StateNotifier<ChatState> {
  final ApiService _apiService;
  final WebSocketService _webSocketService;
  final Ref _ref;

  ChatNotifier(this._apiService, this._webSocketService, this._ref)
    : super(const ChatState()) {
    _initializeWebSocket();
  }

  void _initializeWebSocket() {
    // Listen to connection status
    _webSocketService.statusStream.listen((status) {
      state = state.copyWith(connectionStatus: status);
    });

    // Listen to real-time messages
    _webSocketService.messageStream.listen((message) {
      _handleIncomingMessage(message);
    });

    // Listen to real-time message status updates
    _webSocketService.messageStatusStream.listen((statusUpdate) {
      _handleMessageStatusUpdate(statusUpdate);
    });

    // Listen to real-time typing indicators
    _webSocketService.typingStream.listen((typingIndicator) {
      _handleTypingIndicator(typingIndicator);
    });

    // Listen to privacy settings updates stream
    _webSocketService.privacySettingsStream.listen((privacyUpdate) {
      _handlePrivacySettingsUpdate(privacyUpdate);
    });
  }

  void _handleIncomingMessage(Message message) {
    // Update current user ID if not set
    final currentUser = _ref.read(currentUserProvider);
    final currentUserId = currentUser?.id;

    print(
      'ChatNotifier: _handleIncomingMessage - currentUserId: $currentUserId, message.senderId: ${message.senderId}',
    );

    final currentMessages = List<Message>.from(state.messages);

    // Check if message already exists
    final existingIndex = currentMessages.indexWhere((m) => m.id == message.id);

    if (existingIndex != -1) {
      // Update existing message
      currentMessages[existingIndex] = message;
    } else {
      // Add new message
      currentMessages.add(message);
    }

    // Sort messages by timestamp
    currentMessages.sort((a, b) => a.createdAt.compareTo(b.createdAt));

    state = state.copyWith(
      messages: currentMessages,
      currentUserId: currentUserId,
    );

    print(
      'ChatNotifier: _handleIncomingMessage - Updated state with currentUserId: $currentUserId',
    );
  }

  void _handleMessageStatusUpdate(Map<String, dynamic> statusUpdate) {
    final userId = statusUpdate['userId'] as int;
    final statusData = statusUpdate['statusData'] as Map<String, dynamic>;
    final lastMessage = statusData['last_message'];
    final privacySettings = statusData['privacy_settings'];

    if (lastMessage != null && privacySettings != null) {
      final messageId = lastMessage['id'];
      final newStatus = lastMessage['status'];

      print(
        'ChatNotifier: _handleMessageStatusUpdate - userId: $userId, messageId: $messageId, newStatus: $newStatus',
      );
      print(
        'ChatNotifier: _handleMessageStatusUpdate - privacySettings: $privacySettings',
      );

      // Check privacy settings before updating message status
      bool shouldUpdateStatus = true;

      if (newStatus == 'delivered') {
        // Check if delivery receipts are enabled
        final grantDeliveryReceipts =
            privacySettings['grant_delivery_receipts'] ?? false;
        shouldUpdateStatus = grantDeliveryReceipts;
        print(
          'ChatNotifier: _handleMessageStatusUpdate - delivery receipts enabled: $grantDeliveryReceipts',
        );
      } else if (newStatus == 'read') {
        // Check if read receipts are enabled
        final grantReadReceipts =
            privacySettings['grant_read_receipts'] ?? false;
        shouldUpdateStatus = grantReadReceipts;
        print(
          'ChatNotifier: _handleMessageStatusUpdate - read receipts enabled: $grantReadReceipts',
        );
      }

      if (shouldUpdateStatus) {
        // Update the specific message status in the current messages
        final updatedMessages = state.messages.map((message) {
          if (message.id == messageId) {
            return message.copyWith(status: newStatus);
          }
          return message;
        }).toList();

        state = state.copyWith(messages: updatedMessages);

        print(
          'ChatNotifier: _handleMessageStatusUpdate - Updated message $messageId to status: $newStatus',
        );
      } else {
        print(
          'ChatNotifier: _handleMessageStatusUpdate - Privacy settings prevent updating message $messageId to status: $newStatus',
        );
      }
    }
  }

  void _handleTypingIndicator(TypingIndicator typingIndicator) {
    print(
      'ChatNotifier: _handleTypingIndicator - user: ${typingIndicator.userId}, isTyping: ${typingIndicator.isTyping}',
    );
    print(
      'ChatNotifier: _handleTypingIndicator - current typing indicators: ${state.typingIndicators}',
    );

    final updatedTypingIndicators = Map<int, TypingIndicator>.from(
      state.typingIndicators,
    );

    if (typingIndicator.isTyping) {
      // Update timestamp to current time
      updatedTypingIndicators[typingIndicator.userId] = typingIndicator
          .copyWith(timestamp: DateTime.now());
    } else {
      updatedTypingIndicators.remove(typingIndicator.userId);
    }

    print(
      'ChatNotifier: _handleTypingIndicator - updated typing indicators: $updatedTypingIndicators',
    );

    state = state.copyWith(typingIndicators: updatedTypingIndicators);
  }

  void _handlePrivacySettingsUpdate(PrivacySettingsUpdate privacyUpdate) {
    print(
      'ChatNotifier: _handlePrivacySettingsUpdate - user: ${privacyUpdate.userId}, contact: ${privacyUpdate.contactId}',
    );
    print(
      'ChatNotifier: _handlePrivacySettingsUpdate - current privacy updates: ${state.privacySettingsUpdates}',
    );

    final updatedPrivacyUpdates = Map<int, PrivacySettingsUpdate>.from(
      state.privacySettingsUpdates,
    );

    // Store the privacy settings update
    updatedPrivacyUpdates[privacyUpdate.contactId] = privacyUpdate;

    // Also update the privacy settings for this contact
    final updatedPrivacySettings = Map<int, UserPrivacySettings>.from(
      state.privacySettings,
    );

    updatedPrivacySettings[privacyUpdate.contactId] =
        privacyUpdate.privacySettings;

    print(
      'ChatNotifier: _handlePrivacySettingsUpdate - updated privacy updates: $updatedPrivacyUpdates',
    );
    print(
      'ChatNotifier: _handlePrivacySettingsUpdate - updated privacy settings: $updatedPrivacySettings',
    );

    state = state.copyWith(
      privacySettingsUpdates: updatedPrivacyUpdates,
      privacySettings: updatedPrivacySettings,
    );
  }

  Future<void> loadConversations() async {
    try {
      // Get current user ID
      final currentUser = _ref.read(currentUserProvider);
      final currentUserId = currentUser?.id;

      state = state.copyWith(
        isLoading: true,
        error: null,
        currentUserId: currentUserId, // Ensure currentUserId is set
      );

      final conversations = await _apiService.getConversations();
      state = state.copyWith(
        conversations: conversations,
        isLoading: false,
        error: null,
        currentUserId:
            currentUserId, // Ensure currentUserId is set after loading
      );
    } catch (e) {
      print('ChatProvider: Load conversations error: $e');
      state = state.copyWith(isLoading: false, error: 'خطأ في الاتصال: $e');
    }
  }

  Future<void> loadMessages(int userId) async {
    try {
      // Get current user ID
      final currentUser = _ref.read(currentUserProvider);
      final currentUserId = currentUser?.id;

      print(
        'ChatNotifier: loadMessages - currentUserId: $currentUserId, loading messages for userId: $userId',
      );

      state = state.copyWith(
        isLoading: true,
        error: null,
        currentChatUserId: userId,
        currentUserId: currentUserId,
      );

      final messages = await _apiService.getConversation(userId);

      state = state.copyWith(
        messages: messages,
        isLoading: false,
        error: null,
        currentUserId: currentUserId, // Ensure currentUserId is set
      );

      print(
        'ChatNotifier: loadMessages - Updated state with currentUserId: $currentUserId, loaded ${messages.length} messages',
      );
    } catch (e) {
      print('ChatProvider: Load messages error: $e');
      state = state.copyWith(isLoading: false, error: 'خطأ في الاتصال: $e');
    }
  }

  Future<bool> sendMessage(int recipientId, String content) async {
    try {
      final currentUser = _ref.read(currentUserProvider);
      if (currentUser == null) return false;

      print(
        'ChatNotifier: sendMessage - currentUserId: ${currentUser.id}, recipientId: $recipientId',
      );

      // Create temporary message for immediate UI update
      final tempMessage = Message(
        id: DateTime.now().millisecondsSinceEpoch, // Temporary ID
        senderId: currentUser.id,
        receiverId: recipientId,
        message: content,
        status: 'sent',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        isEdited: false,
        isDeletedForEveryone: false,
        isDeletedForSender: false,
        isDeletedForReceiver: false,
      );

      // Add to current messages
      final currentMessages = List<Message>.from(state.messages);
      currentMessages.add(tempMessage);
      state = state.copyWith(
        messages: currentMessages,
        currentUserId: currentUser.id, // Ensure currentUserId is set
      );

      // Send to server
      final sentMessage = await _apiService.sendMessage(recipientId, content);

      // Replace temporary message with real one
      final updatedMessages = List<Message>.from(state.messages);
      final tempIndex = updatedMessages.indexWhere(
        (m) => m.id == tempMessage.id,
      );

      if (tempIndex != -1) {
        updatedMessages[tempIndex] = sentMessage;
      } else {
        updatedMessages.add(sentMessage);
      }

      state = state.copyWith(
        messages: updatedMessages,
        currentUserId: currentUser.id, // Ensure currentUserId is set
      );
      return true;
    } catch (e) {
      print('ChatProvider: Send message error: $e');
      state = state.copyWith(error: 'خطأ في الاتصال: $e');
      return false;
    }
  }

  Future<void> markMessageAsRead(int messageId) async {
    try {
      print(
        'ChatNotifier: markMessageAsRead - marking messageId: $messageId as read',
      );

      await _apiService.markMessageAsRead(messageId);

      // Update local messages
      final updatedMessages = state.messages.map((message) {
        if (message.id == messageId && message.status != 'read') {
          return message.copyWith(status: 'read');
        }
        return message;
      }).toList();

      state = state.copyWith(messages: updatedMessages);

      print('ChatNotifier: markMessageAsRead - updated local state');
    } catch (e) {
      print('ChatProvider: Mark message as read error: $e');
    }
  }

  Future<bool> editMessage(int messageId, String newContent) async {
    try {
      final success = await _apiService.editMessage(
        messageId.toString(),
        newContent,
      );

      if (success) {
        // Update local messages
        final updatedMessages = state.messages.map((message) {
          if (message.id == messageId) {
            return message.copyWith(
              message: newContent,
              isEdited: true,
              editedAt: DateTime.now(),
            );
          }
          return message;
        }).toList();

        state = state.copyWith(messages: updatedMessages);
        return true;
      } else {
        state = state.copyWith(error: 'فشل في تعديل الرسالة');
        return false;
      }
    } catch (e) {
      print('ChatProvider: Edit message error: $e');
      state = state.copyWith(error: 'خطأ في الاتصال: $e');
      return false;
    }
  }

  Future<bool> deleteMessageForEveryone(int messageId) async {
    try {
      final success = await _apiService.deleteMessageForEveryone(
        messageId.toString(),
      );

      if (success) {
        // Update local messages
        final updatedMessages = state.messages.map((message) {
          if (message.id == messageId) {
            return message.copyWith(isDeletedForEveryone: true);
          }
          return message;
        }).toList();

        state = state.copyWith(messages: updatedMessages);
        return true;
      } else {
        state = state.copyWith(error: 'فشل في حذف الرسالة');
        return false;
      }
    } catch (e) {
      print('ChatProvider: Delete message for everyone error: $e');
      state = state.copyWith(error: 'خطأ في الاتصال: $e');
      return false;
    }
  }

  Future<void> deleteConversation(int userId) async {
    try {
      final success = await _apiService.deleteConversation(userId.toString());

      if (success) {
        // Remove from conversations
        final updatedConversations = state.conversations
            .where((conv) => conv['user_id'] != userId)
            .toList();

        state = state.copyWith(conversations: updatedConversations);

        // Clear messages if this is the current chat
        if (state.currentChatUserId == userId) {
          state = state.copyWith(messages: []);
        }
      } else {
        state = state.copyWith(error: 'فشل في حذف المحادثة');
      }
    } catch (e) {
      print('ChatProvider: Delete conversation error: $e');
      state = state.copyWith(error: 'خطأ في الاتصال: $e');
    }
  }

  Future<void> blockUser(int userId) async {
    try {
      final success = await _apiService.blockUser(userId.toString());

      if (success) {
        // Remove from conversations
        final updatedConversations = state.conversations
            .where((conv) => conv['user_id'] != userId)
            .toList();

        state = state.copyWith(conversations: updatedConversations);

        // Clear messages if this is the current chat
        if (state.currentChatUserId == userId) {
          state = state.copyWith(messages: []);
        }
      } else {
        state = state.copyWith(error: 'فشل في حظر المستخدم');
      }
    } catch (e) {
      print('ChatProvider: Block user error: $e');
      state = state.copyWith(error: 'خطأ في الاتصال: $e');
    }
  }

  Future<void> unblockUser(int userId) async {
    try {
      final success = await _apiService.unblockUser(userId.toString());

      if (success) {
        // User unblocked successfully
        state = state.copyWith(error: null);
      } else {
        state = state.copyWith(error: 'فشل في إلغاء حظر المستخدم');
      }
    } catch (e) {
      print('ChatProvider: Unblock user error: $e');
      state = state.copyWith(error: 'خطأ في الاتصال: $e');
    }
  }

  void clearError() {
    state = state.copyWith(error: null);
  }

  // Load conversation for a specific user
  Future<void> loadConversation(int userId) async {
    try {
      // Get current user ID
      final currentUser = _ref.read(currentUserProvider);
      final currentUserId = currentUser?.id;

      print(
        'ChatNotifier: loadConversation - currentUserId: $currentUserId, loading conversation for userId: $userId',
      );

      state = state.copyWith(
        isLoading: true,
        error: null,
        currentChatUserId: userId,
        currentUserId: currentUserId, // Ensure currentUserId is set
      );

      final messages = await _apiService.getConversation(userId);
      state = state.copyWith(
        messages: messages,
        isLoading: false,
        currentUserId:
            currentUserId, // Ensure currentUserId is set after loading
      );

      print(
        'ChatNotifier: loadConversation - Updated state with currentUserId: $currentUserId, loaded ${messages.length} messages',
      );
    } catch (e) {
      print('ChatNotifier: Error loading conversation: $e');
      state = state.copyWith(
        error: 'خطأ في تحميل المحادثة: $e',
        isLoading: false,
      );
    }
  }

  // Load conversation silently without UI updates
  Future<void> loadConversationSilently(int userId) async {
    try {
      // Get current user ID
      final currentUser = _ref.read(currentUserProvider);
      final currentUserId = currentUser?.id;

      final messages = await _apiService.getConversation(userId);
      state = state.copyWith(
        messages: messages,
        currentUserId: currentUserId, // Ensure currentUserId is set
      );
    } catch (e) {
      print('ChatNotifier: Error loading conversation silently: $e');
      state = state.copyWith(error: 'خطأ في تحميل المحادثة: $e');
    }
  }

  // Get real-time message stream
  Stream<Message> get realTimeMessageStream {
    return _webSocketService.messageStream;
  }

  // Reload privacy settings
  Future<void> reloadPrivacySettings(int userId) async {
    try {
      // This would typically fetch privacy settings from the server
      // For now, we'll just clear any existing error
      state = state.copyWith(error: null);
    } catch (e) {
      print('ChatNotifier: Error reloading privacy settings: $e');
    }
  }

  // Mark messages as delivered
  Future<void> markMessagesAsDelivered(int userId) async {
    try {
      print(
        'ChatNotifier: markMessagesAsDelivered - marking messages from userId: $userId as delivered',
      );

      // Check privacy settings before marking as delivered
      final privacySettings = getPrivacySettings(userId);
      if (privacySettings != null && !privacySettings.grantDeliveryReceipts) {
        print(
          'ChatNotifier: markMessagesAsDelivered - delivery receipts disabled for user $userId',
        );
        return;
      }

      // Call API to mark messages as delivered on server
      await _apiService.markMessagesAsDelivered(userId);

      // Update local state only if privacy settings allow
      if (privacySettings == null || privacySettings.grantDeliveryReceipts) {
        final updatedMessages = state.messages.map((message) {
          if (message.senderId == userId && message.status == 'sent') {
            return message.copyWith(status: 'delivered');
          }
          return message;
        }).toList();

        state = state.copyWith(messages: updatedMessages);

        print('ChatNotifier: markMessagesAsDelivered - updated local state');
      }
    } catch (e) {
      print('ChatNotifier: Error marking messages as delivered: $e');
    }
  }

  // Get privacy settings for a user
  UserPrivacySettings? getPrivacySettings(int userId) {
    return state.privacySettings[userId];
  }

  // Mark conversation as read
  Future<void> markConversationAsRead(int userId) async {
    try {
      print(
        'ChatNotifier: markConversationAsRead - marking conversation with userId: $userId as read',
      );

      // Check privacy settings before marking as read
      final privacySettings = getPrivacySettings(userId);
      if (privacySettings != null && !privacySettings.grantReadReceipts) {
        print(
          'ChatNotifier: markConversationAsRead - read receipts disabled for user $userId',
        );
        return;
      }

      // Call API to mark conversation as read on server
      await _apiService.markConversationAsRead(userId);

      // Update local state only if privacy settings allow
      if (privacySettings == null || privacySettings.grantReadReceipts) {
        final updatedMessages = state.messages.map((message) {
          if (message.senderId == userId && message.status == 'delivered') {
            return message.copyWith(status: 'read');
          }
          return message;
        }).toList();

        state = state.copyWith(messages: updatedMessages);

        print('ChatNotifier: markConversationAsRead - updated local state');
      }
    } catch (e) {
      print('ChatNotifier: Error marking conversation as read: $e');
    }
  }

  // Mark messages as read
  Future<void> markMessagesAsRead(int userId) async {
    try {
      print(
        'ChatNotifier: markMessagesAsRead - marking messages from userId: $userId as read',
      );

      // Check privacy settings before marking as read
      final privacySettings = getPrivacySettings(userId);
      if (privacySettings != null && !privacySettings.grantReadReceipts) {
        print(
          'ChatNotifier: markMessagesAsRead - read receipts disabled for user $userId',
        );
        return;
      }

      // Call API to mark messages as read on server
      await _apiService.markMessagesAsRead(userId);

      // Update local state only if privacy settings allow
      if (privacySettings == null || privacySettings.grantReadReceipts) {
        final updatedMessages = state.messages.map((message) {
          if (message.senderId == userId && message.status == 'delivered') {
            return message.copyWith(status: 'read');
          }
          return message;
        }).toList();

        state = state.copyWith(messages: updatedMessages);

        print('ChatNotifier: markMessagesAsRead - updated local state');
      }
    } catch (e) {
      print('ChatNotifier: Error marking messages as read: $e');
    }
  }

  // Get total unread count across all conversations
  int getUnreadCount() {
    int totalUnread = 0;
    for (final conversation in state.conversations) {
      totalUnread += (conversation['unread_count'] as int?) ?? 0;
    }
    return totalUnread;
  }

  // Load privacy settings for a user
  Future<void> loadPrivacySettings(int userId) async {
    try {
      // Don't update loading state to avoid widget tree issues
      // state = state.copyWith(isLoading: true, error: null);

      // Load privacy settings from API
      final settingsData = await _apiService.getPrivacySettings(userId);
      final privacySettings = UserPrivacySettings.fromJson(settingsData);

      // Update state with new privacy settings
      final updatedSettings = Map<int, UserPrivacySettings>.from(
        state.privacySettings,
      );
      updatedSettings[userId] = privacySettings;

      state = state.copyWith(
        privacySettings: updatedSettings,
        error: null, // Clear any existing errors
      );

      print(
        'ChatNotifier: loadPrivacySettings - loaded privacy settings for user $userId: $privacySettings',
      );
      print(
        'ChatNotifier: loadPrivacySettings - receivePrivateImages: ${privacySettings.receivePrivateImages}',
      );
    } catch (e) {
      print('ChatNotifier: Error loading privacy settings: $e');
      // Don't update state during error to avoid widget tree issues
      // state = state.copyWith(
      //   error: 'خطأ في تحميل إعدادات الخصوصية: $e',
      //   isLoading: false,
      // );
    }
  }

  // Update my privacy settings
  Future<void> updateMyPrivacySettings(
    int userId,
    Map<String, dynamic> updateData,
  ) async {
    try {
      // Don't update loading state to avoid widget tree issues
      // state = state.copyWith(isLoading: true, error: null);

      // Update privacy settings via API
      final result = await _apiService.updateMyPrivacySettings(
        userId,
        updateData,
      );

      if (result['success'] == true) {
        // Reload privacy settings to get updated data
        await loadPrivacySettings(userId);
      } else {
        // Don't update state during error to avoid widget tree issues
        // state = state.copyWith(
        //   error: result['message'] ?? 'فشل في تحديث إعدادات الخصوصية',
        //   isLoading: false,
        // );
        print('Failed to update privacy settings: ${result['message']}');
      }
    } catch (e) {
      print('ChatNotifier: Error updating privacy settings: $e');
      // Don't update state during error to avoid widget tree issues
      // state = state.copyWith(
      //   error: 'خطأ في تحديث إعدادات الخصوصية: $e',
      //   isLoading: false,
      // );
    }
  }

  void clearMessages() {
    state = state.copyWith(messages: []);
  }

  void setCurrentChatUser(int? userId) {
    state = state.copyWith(currentChatUserId: userId);
  }

  // Typing indicator methods
  Future<void> sendTypingStatus(int recipientId, bool isTyping) async {
    try {
      final currentUser = _ref.read(currentUserProvider);
      if (currentUser == null) return;

      print(
        'ChatNotifier: sendTypingStatus - sending typing status: $isTyping to user: $recipientId',
      );

      // Send typing status to server
      await _apiService.sendTypingStatus(recipientId, isTyping);

      // Update local typing indicator for current user
      final typingIndicator = TypingIndicator(
        userId: currentUser.id,
        userName: currentUser.name,
        userNickname: currentUser.nickname ?? currentUser.name,
        isTyping: isTyping,
        timestamp: DateTime.now(),
      );

      final updatedTypingIndicators = Map<int, TypingIndicator>.from(
        state.typingIndicators,
      );
      updatedTypingIndicators[currentUser.id] = typingIndicator;

      state = state.copyWith(typingIndicators: updatedTypingIndicators);
    } catch (e) {
      print('ChatNotifier: Error sending typing status: $e');
    }
  }

  void updateTypingIndicator(TypingIndicator typingIndicator) {
    print(
      'ChatNotifier: updateTypingIndicator - user: ${typingIndicator.userId}, isTyping: ${typingIndicator.isTyping}',
    );

    final updatedTypingIndicators = Map<int, TypingIndicator>.from(
      state.typingIndicators,
    );

    if (typingIndicator.isTyping) {
      updatedTypingIndicators[typingIndicator.userId] = typingIndicator;
    } else {
      updatedTypingIndicators.remove(typingIndicator.userId);
    }

    state = state.copyWith(typingIndicators: updatedTypingIndicators);
  }

  void clearTypingIndicator(int userId) {
    print(
      'ChatNotifier: clearTypingIndicator - clearing typing indicator for user: $userId',
    );

    final updatedTypingIndicators = Map<int, TypingIndicator>.from(
      state.typingIndicators,
    );
    updatedTypingIndicators.remove(userId);

    state = state.copyWith(typingIndicators: updatedTypingIndicators);
  }

  TypingIndicator? getTypingIndicator(int userId) {
    return state.typingIndicators[userId];
  }

  List<TypingIndicator> getTypingIndicatorsForChat(int chatUserId) {
    return state.typingIndicators.values
        .where(
          (indicator) => indicator.userId == chatUserId && indicator.isTyping,
        )
        .toList();
  }

  // Get real-time typing indicator stream
  Stream<TypingIndicator> get realTimeTypingStream {
    return _webSocketService.typingStream;
  }

  // Privacy settings methods
  Future<void> updatePrivacySettings(
    int contactId,
    Map<String, bool> settings,
  ) async {
    try {
      print(
        'ChatNotifier: updatePrivacySettings - contactId: $contactId, settings: $settings',
      );
      await ApiService.instance.updatePrivacySettings(contactId, settings);
      print(
        'ChatNotifier: updatePrivacySettings - privacy settings updated successfully',
      );
    } catch (e) {
      print('ChatNotifier: Error updating privacy settings: $e');
    }
  }

  Stream<PrivacySettingsUpdate> get realTimePrivacySettingsStream {
    return _webSocketService.privacySettingsStream;
  }

  // Connect to WebSocket service
  Future<void> connectWebSocket({
    required String token,
    required int userId,
  }) async {
    print(
      'ChatNotifier: connectWebSocket - connecting with token and userId: $userId',
    );

    // Update state with current user ID
    state = state.copyWith(currentUserId: userId);

    await _webSocketService.connect(token: token, userId: userId);
  }

  // Disconnect from WebSocket service
  Future<void> disconnectWebSocket() async {
    print('ChatNotifier: disconnectWebSocket - disconnecting');
    await _webSocketService.disconnect();
  }
}

// Chat Provider
final chatProvider = StateNotifierProvider<ChatNotifier, ChatState>((ref) {
  final apiService = ref.watch(apiServiceProvider);
  final webSocketService = ref.watch(webSocketServiceProvider);

  return ChatNotifier(apiService, webSocketService, ref);
});

// Convenience providers
final messagesProvider = Provider<List<Message>>((ref) {
  return ref.watch(chatProvider).messages;
});

final conversationsProvider = Provider<List<Map<String, dynamic>>>((ref) {
  return ref.watch(chatProvider).conversations;
});

final chatLoadingProvider = Provider<bool>((ref) {
  return ref.watch(chatProvider).isLoading;
});

final chatErrorProvider = Provider<String?>((ref) {
  return ref.watch(chatProvider).error;
});

final currentChatUserIdProvider = Provider<int?>((ref) {
  return ref.watch(chatProvider).currentChatUserId;
});

final connectionStatusProvider = Provider<String>((ref) {
  return ref.watch(chatProvider).connectionStatus;
});

final typingIndicatorsProvider = Provider<Map<int, TypingIndicator>>((ref) {
  return ref.watch(chatProvider).typingIndicators;
});

final privacySettingsUpdatesProvider =
    Provider<Map<int, PrivacySettingsUpdate>>((ref) {
      return ref.watch(chatProvider).privacySettingsUpdates;
    });
