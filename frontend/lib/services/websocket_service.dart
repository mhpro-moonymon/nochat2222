import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/message.dart';
import '../models/typing_indicator.dart';
import '../models/privacy_settings_update.dart';
import 'api_service.dart';

class WebSocketService {
  static final WebSocketService _instance = WebSocketService._internal();
  factory WebSocketService() => _instance;
  WebSocketService._internal();

  StreamController<Message> _messageController =
      StreamController<Message>.broadcast();
  StreamController<String> _statusController =
      StreamController<String>.broadcast();
  StreamController<Map<String, dynamic>> _messageStatusController =
      StreamController<Map<String, dynamic>>.broadcast();
  StreamController<TypingIndicator> _typingController =
      StreamController<TypingIndicator>.broadcast();
  StreamController<PrivacySettingsUpdate> _privacySettingsController =
      StreamController<PrivacySettingsUpdate>.broadcast();
  Timer? _pollingTimer;
  Timer? _statusPollingTimer;
  Timer? _typingPollingTimer;
  Timer? _privacySettingsPollingTimer;

  bool _isConnected = false;
  String? _currentToken;
  int? _currentUserId;

  Stream<Message> get messageStream => _messageController.stream;
  Stream<String> get statusStream => _statusController.stream;
  Stream<Map<String, dynamic>> get messageStatusStream =>
      _messageStatusController.stream;
  Stream<TypingIndicator> get typingStream => _typingController.stream;
  Stream<PrivacySettingsUpdate> get privacySettingsStream =>
      _privacySettingsController.stream;
  bool get isConnected => _isConnected;

  // Get WebSocket URL based on platform (currently not used but kept for future use)
  // String get _websocketUrl {
  //   if (kIsWeb) {
  //     // For web platform, use localhost
  //     return 'http://localhost:8000/websocket.php';
  //   } else {
  //     // For mobile platform, use 10.0.2.2
  //     return 'http://10.0.2.2:8000/websocket.php';
  //   }
  // }

  Future<void> connect({required String token, required int userId}) async {
    if (_isConnected && _currentToken == token) {
      debugPrint('Real-time service already connected');
      return;
    }

    _currentToken = token;
    _currentUserId = userId;

    try {
      // Close existing connection if any
      await disconnect();

      _isConnected = true;
      _statusController.add('connected');
      debugPrint('Real-time service connected successfully');

      // Start polling for new messages every 5 seconds (reduced frequency)
      _pollingTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
        _checkForNewMessages();
      });

      // Start polling for message status updates every 8 seconds (reduced frequency)
      _statusPollingTimer = Timer.periodic(const Duration(seconds: 8), (timer) {
        _checkForMessageStatusUpdates();
      });

      // Start polling for typing indicators every 3 seconds (reduced frequency)
      _typingPollingTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
        debugPrint(
          'WebSocketService: Starting typing indicators check - timer tick',
        );
        _checkForTypingIndicators();
      });
      debugPrint('WebSocketService: Typing polling timer started');

      // Start privacy settings polling every 15 seconds (significantly reduced)
      _privacySettingsPollingTimer = Timer.periodic(
        const Duration(seconds: 15),
        (timer) {
          debugPrint(
            'WebSocketService: Starting privacy settings check - timer tick',
          );
          _checkForPrivacySettingsUpdates();
        },
      );
      debugPrint('WebSocketService: Privacy settings polling timer started');
    } catch (e) {
      debugPrint('Failed to connect real-time service: $e');
      _isConnected = false;
      _statusController.add('error');
    }
  }

  Future<void> _checkForNewMessages() async {
    if (!_isConnected || _currentToken == null || _currentUserId == null) {
      return;
    }

    try {
      // Check for new messages via API
      final newMessages = await ApiService.instance.getNewMessages(
        _currentUserId!,
      );

      for (final messageData in newMessages) {
        final message = Message.fromJson(messageData);
        _messageController.add(message);
        debugPrint(
          'New message received: ${message.message} from user ${message.senderId}',
        );
      }
    } catch (e) {
      debugPrint('Error checking for new messages: $e');
    }
  }

  Future<void> _checkForMessageStatusUpdates() async {
    if (!_isConnected || _currentToken == null || _currentUserId == null) {
      return;
    }

    try {
      // Get all conversations to check for status updates
      final conversations = await ApiService.instance.getConversations();

      for (final conversation in conversations) {
        final userId = conversation['user']?['id'] ?? conversation['user_id'];
        if (userId != null) {
          try {
            // Check message status for this conversation
            final statusData = await ApiService.instance.getMessageStatus(
              userId,
            );

            _messageStatusController.add({
              'userId': userId,
              'statusData': statusData,
            });
            debugPrint(
              'Message status update for user $userId: ${statusData['last_message']?['status']}',
            );
          } catch (e) {
            debugPrint('Error getting message status for user $userId: $e');
          }
        }
      }
    } catch (e) {
      debugPrint('Error checking for message status updates: $e');
    }
  }

  Future<void> disconnect() async {
    _pollingTimer?.cancel();
    _pollingTimer = null;
    _statusPollingTimer?.cancel();
    _statusPollingTimer = null;
    _typingPollingTimer?.cancel();
    _typingPollingTimer = null;
    _privacySettingsPollingTimer?.cancel();
    _privacySettingsPollingTimer = null;
    _isConnected = false;
    _statusController.add('disconnected');
  }

  Future<void> sendMessage(int receiverId, String message) async {
    // Always use HTTP API for sending messages
    await ApiService.instance.sendMessage(receiverId, message);
    debugPrint('Message sent via HTTP API');
  }

  Future<void> _checkForTypingIndicators() async {
    if (!_isConnected || _currentToken == null || _currentUserId == null) {
      debugPrint(
        'WebSocketService: _checkForTypingIndicators - not connected or missing data',
      );
      return;
    }

    try {
      debugPrint(
        'WebSocketService: _checkForTypingIndicators - checking for typing indicators',
      );
      // Get all conversations to check for typing indicators
      final conversations = await ApiService.instance.getConversations();
      debugPrint(
        'WebSocketService: _checkForTypingIndicators - found ${conversations.length} conversations',
      );

      for (final conversation in conversations) {
        final userId = conversation['user']?['id'] ?? conversation['user_id'];
        debugPrint(
          'WebSocketService: _checkForTypingIndicators - checking user $userId',
        );
        debugPrint(
          'WebSocketService: _checkForTypingIndicators - conversation data: $conversation',
        );
        if (userId != null && userId != _currentUserId) {
          try {
            // Check typing indicators for this conversation
            debugPrint(
              'WebSocketService: _checkForTypingIndicators - calling API for user $userId',
            );
            final typingIndicators = await ApiService.instance
                .getTypingIndicators(userId);
            debugPrint(
              'WebSocketService: _checkForTypingIndicators - got ${typingIndicators.length} indicators for user $userId',
            );

            for (final typingData in typingIndicators) {
              final typingIndicator = TypingIndicator.fromJson(typingData);
              _typingController.add(typingIndicator);
              debugPrint(
                'Typing indicator received: user ${typingIndicator.userId} is typing: ${typingIndicator.isTyping}',
              );
              debugPrint('Typing indicator data: $typingData');
            }
          } catch (e) {
            debugPrint('Error getting typing indicators for user $userId: $e');
          }
        }
      }
    } catch (e) {
      debugPrint('Error checking for typing indicators: $e');
    }
  }

  Future<void> sendTypingStatus(int recipientId, bool isTyping) async {
    // Always use HTTP API for sending typing status
    await ApiService.instance.sendTypingStatus(recipientId, isTyping);
    debugPrint('Typing status sent via HTTP API');
  }

  Future<void> _checkForPrivacySettingsUpdates() async {
    if (!_isConnected || _currentToken == null || _currentUserId == null) {
      debugPrint(
        'WebSocketService: _checkForPrivacySettingsUpdates - not connected or missing data',
      );
      return;
    }

    try {
      debugPrint(
        'WebSocketService: _checkForPrivacySettingsUpdates - checking for privacy settings updates',
      );
      // Get all conversations to check for privacy settings updates
      final conversations = await ApiService.instance.getConversations();
      debugPrint(
        'WebSocketService: _checkForPrivacySettingsUpdates - found ${conversations.length} conversations',
      );

      for (final conversation in conversations) {
        final userId = conversation['user']?['id'] ?? conversation['user_id'];
        debugPrint(
          'WebSocketService: _checkForPrivacySettingsUpdates - checking user $userId',
        );

        if (userId != null && userId != _currentUserId) {
          try {
            // Check privacy settings updates for this conversation
            debugPrint(
              'WebSocketService: _checkForPrivacySettingsUpdates - calling API for user $userId',
            );
            final privacyUpdates = await ApiService.instance
                .getPrivacySettingsUpdates(userId);
            debugPrint(
              'WebSocketService: _checkForPrivacySettingsUpdates - got ${privacyUpdates.length} updates for user $userId',
            );

            for (final updateData in privacyUpdates) {
              final privacyUpdate = PrivacySettingsUpdate.fromJson(updateData);
              _privacySettingsController.add(privacyUpdate);
              debugPrint(
                'Privacy settings update received: user ${privacyUpdate.userId} updated settings for contact ${privacyUpdate.contactId}',
              );
              debugPrint('Privacy settings update data: $updateData');
            }
          } catch (e) {
            debugPrint(
              'Error getting privacy settings updates for user $userId: $e',
            );
          }
        }
      }
    } catch (e) {
      debugPrint('Error checking for privacy settings updates: $e');
    }
  }

  void dispose() {
    disconnect();
    _messageController.close();
    _statusController.close();
    _messageStatusController.close();
    _typingController.close();
    _privacySettingsController.close();
  }
}
