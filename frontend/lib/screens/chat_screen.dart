import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/riverpod/providers.dart';
import '../models/user.dart';
import '../models/message.dart';
import '../services/api_service.dart';
import '../widgets/privacy_header_widget.dart';

class _AppLifecycleObserver extends WidgetsBindingObserver {
  final VoidCallback onResume;

  _AppLifecycleObserver({required this.onResume});

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      onResume();
    }
  }
}

class ChatScreen extends ConsumerStatefulWidget {
  final User user;

  const ChatScreen({super.key, required this.user});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen>
    with TickerProviderStateMixin, RouteAware, WidgetsBindingObserver {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  Timer? _messageRefreshTimer;
  Timer? _typingTimer;
  bool _isAutoScrolling = false;
  bool _isSending = false;
  bool _isTyping = false;
  late AnimationController _typingAnimationController;
  late AnimationController _messageAnimationController;
  late Animation<double> _typingAnimation;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // Initialize animations
    _typingAnimationController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _messageAnimationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _typingAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _typingAnimationController,
        curve: Curves.easeInOut,
      ),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadConversation();
      _startRealTimeListener();
    });

    // Start a timer to refresh messages every 2 seconds
    _messageRefreshTimer = Timer.periodic(
      const Duration(seconds: 2),
      (timer) => _refreshMessages(),
    );

    // Periodically rebuild to hide old typing indicators
    Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {});
      } else {
        timer.cancel();
      }
    });

    // Don't start privacy timer - it's annoying
    // _privacyRefreshTimer = Timer.periodic(
    //   const Duration(seconds: 5),
    //   (timer) => _refreshPrivacySettings(),
    // );

    // Listen to app lifecycle changes
    WidgetsBinding.instance.addObserver(
      _AppLifecycleObserver(
        onResume: () {
          // Refresh messages when app comes to foreground
          _refreshMessages();
        },
      ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _messageController.dispose();
    _scrollController.dispose();
    _messageRefreshTimer?.cancel();
    _typingTimer?.cancel();
    _typingAnimationController.dispose();
    _messageAnimationController.dispose();
    super.dispose();
  }

  @override
  void didPopNext() {
    // Called when returning to this screen from another screen (e.g., from settings)
    print(
      'ChatScreen: didPopNext - reloading conversation and privacy settings',
    );
    _loadConversation();
  }

  @override
  void didPushNext() {
    // Called when navigating away from this screen
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      // Reload conversation and privacy settings when app is resumed
      print(
        'ChatScreen: App resumed - reloading conversation and privacy settings',
      );
      _loadConversation();
    }
  }

  void _startRealTimeListener() {
    // Listen to real-time messages from WebSocket
    final chatNotifier = ref.read(chatProvider.notifier);

    chatNotifier.realTimeMessageStream.listen((message) {
      // Check if this message is for the current conversation
      if (message.senderId == widget.user.id ||
          message.receiverId == widget.user.id) {
        // Animate new message appearance
        _messageAnimationController.forward().then((_) {
          _messageAnimationController.reset();
        });

        // Scroll to bottom when new message arrives
        _scrollToBottom();

        // Haptic feedback for incoming messages
        if (message.senderId == widget.user.id) {
          HapticFeedback.lightImpact();
        }
      }
    });
  }

  Future<void> _refreshMessages() async {
    if (!mounted) return; // Check if widget is still mounted

    final chatState = ref.read(chatProvider);
    final chatNotifier = ref.read(chatProvider.notifier);
    final previousMessageCount = chatState.messages.length;

    // Load conversation silently without triggering UI rebuild
    await chatNotifier.loadConversationSilently(widget.user.id);

    // Check if user is blocked
    if (chatState.error == 'blocked_user') {
      // Navigate back to users list
      Navigator.pop(context);
      return;
    }

    // Check if new messages were added
    final currentMessageCount = ref.read(chatProvider).messages.length;
    if (currentMessageCount > previousMessageCount) {
      // New messages arrived, scroll to bottom
      _scrollToBottom();
      // Trigger a minimal UI update only for new messages
      if (mounted) {
        setState(() {
          // This will only update the message list, not the entire screen
        });
      }
    }
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients && !_isAutoScrolling) {
      _isAutoScrolling = true;
      _scrollController
          .animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          )
          .then((_) {
            _isAutoScrolling = false;
          });
    }
  }

  void _startTyping() {
    print(
      'ChatScreen: _startTyping called for user ${widget.user.id} - _isTyping: $_isTyping',
    );
    if (!_isTyping) {
      _isTyping = true;
      final chatNotifier = ref.read(chatProvider.notifier);
      chatNotifier.sendTypingStatus(widget.user.id, true);
      print('ChatScreen: _startTyping - sent typing status: true');

      // Set timer to stop typing after 3 seconds of inactivity
      _typingTimer?.cancel();
      _typingTimer = Timer(const Duration(seconds: 3), () {
        print('ChatScreen: _startTyping - timer expired, calling _stopTyping');
        _stopTyping();
      });
    } else {
      print('ChatScreen: _startTyping - already typing, resetting timer');
      // Reset the timer if user is still typing
      _typingTimer?.cancel();
      _typingTimer = Timer(const Duration(seconds: 3), () {
        print(
          'ChatScreen: _startTyping - timer expired (reset), calling _stopTyping',
        );
        _stopTyping();
      });
    }
  }

  void _stopTyping() {
    print('ChatScreen: _stopTyping called - _isTyping: $_isTyping');
    if (_isTyping) {
      _isTyping = false;
      final chatNotifier = ref.read(chatProvider.notifier);
      chatNotifier.sendTypingStatus(widget.user.id, false);
      print('ChatScreen: _stopTyping - sent typing status: false');
      _typingTimer?.cancel();
    } else {
      print('ChatScreen: _stopTyping - already not typing, skipping');
    }
  }

  Future<void> _loadConversation() async {
    final chatNotifier = ref.read(chatProvider.notifier);
    await chatNotifier.loadConversation(widget.user.id);

    // Check if user is blocked
    final chatState = ref.read(chatProvider);
    if (chatState.error == 'blocked_user') {
      // Navigate back to users list
      Navigator.pop(context);
      return;
    }

    // Reload privacy settings from backend to ensure we have the latest
    // Use Future.microtask to avoid modifying provider during widget build
    Future.microtask(() async {
      await chatNotifier.reloadPrivacySettings(widget.user.id);
    });

    // Mark messages as delivered (when user opens the conversation)
    // Only mark as delivered if there are messages from this user
    final hasMessagesFromUser = chatState.messages.any(
      (message) =>
          message.senderId == widget.user.id && message.status == 'sent',
    );

    if (hasMessagesFromUser) {
      print(
        'ChatScreen: _loadConversation - marking messages as delivered for user ${widget.user.id}',
      );
      await chatNotifier.markMessagesAsDelivered(widget.user.id);
    }

    // Mark conversation as read only if privacy settings allow
    final privacySettings = chatNotifier.getPrivacySettings(widget.user.id);
    if (privacySettings?.grantReadReceipts == true) {
      await chatNotifier.markConversationAsRead(widget.user.id);
      await chatNotifier.markMessagesAsRead(widget.user.id);
    }

    // Scroll to bottom
    _scrollToBottom();
  }

  Future<void> _sendMessage() async {
    if (_messageController.text.trim().isEmpty || _isSending) return;

    // Stop typing when sending message
    _stopTyping();

    setState(() {
      _isSending = true;
    });

    final messageText = _messageController.text.trim();
    _messageController.clear();

    // Start typing animation
    _typingAnimationController.repeat(reverse: true);

    final chatNotifier = ref.read(chatProvider.notifier);
    final success = await chatNotifier.sendMessage(widget.user.id, messageText);

    setState(() {
      _isSending = false;
    });

    _typingAnimationController.stop();
    _typingAnimationController.reset();

    if (success) {
      // Animate message appearance
      _messageAnimationController.forward();

      // Scroll to bottom after sending message
      _scrollToBottom();
      // Refresh messages to get latest status
      _refreshMessages();
    }
  }

  Widget _buildMessageStatus(String status) {
    IconData icon;
    Color color;

    switch (status) {
      case 'sent':
        icon = Icons.check;
        color = Colors.grey;
        break;
      case 'delivered':
        icon = Icons.done_all;
        color = Colors.grey;
        break;
      case 'read':
        icon = Icons.done_all;
        color = Colors.green; // Changed to green for read receipts
        break;
      default:
        icon = Icons.access_time;
        color = Colors.grey;
    }

    return Icon(icon, size: 12, color: color);
  }

  String _formatTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inDays > 0) {
      return '${dateTime.day}/${dateTime.month}';
    } else {
      return '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
    }
  }

  // Check if we should show private images
  bool _shouldShowPrivateImages() {
    // Use ref.watch to ensure UI rebuilds when privacy settings change
    final chatState = ref.watch(chatProvider);
    final privacySettings = chatState.privacySettings[widget.user.id];

    print('ChatScreen: _shouldShowPrivateImages - user: ${widget.user.name}');
    print(
      'ChatScreen: _shouldShowPrivateImages - privacySettings: $privacySettings',
    );
    print(
      'ChatScreen: _shouldShowPrivateImages - receivePrivateImages: ${privacySettings?.receivePrivateImages}',
    );
    print(
      'ChatScreen: _shouldShowPrivateImages - grantPrivateImages: ${privacySettings?.grantPrivateImages}',
    );

    // Check if we have granted permission to see the other user's private images
    // grantPrivateImages reflects what we grant to the other user
    // But for display, we need to check what the other user grants to us
    final shouldShow = privacySettings?.receivePrivateImages == true;

    print('ChatScreen: _shouldShowPrivateImages - shouldShow: $shouldShow');

    return shouldShow;
  }

  // Build private images section
  Widget _buildPrivateImagesSection() {
    // Use ref.watch to ensure UI rebuilds when privacy settings change
    ref.watch(chatProvider);
    final user = widget.user;
    final privateImages = [
      user.privateImage1,
      user.privateImage2,
      user.privateImage3,
      user.privateImage4,
    ].where((image) => image != null && image.isNotEmpty).toList();

    print(
      'ChatScreen: User ${user.name} private images: ${privateImages.length}',
    );
    print('ChatScreen: privateImage1: ${user.privateImage1}');
    print('ChatScreen: privateImage2: ${user.privateImage2}');
    print('ChatScreen: privateImage3: ${user.privateImage3}');
    print('ChatScreen: privateImage4: ${user.privateImage4}');

    if (privateImages.isEmpty) {
      print('ChatScreen: No private images found, returning SizedBox.shrink()');
      return const SizedBox.shrink();
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        crossAxisSpacing: 2,
        mainAxisSpacing: 2,
        childAspectRatio: 1,
        mainAxisExtent: 80,
      ),
      itemCount: privateImages.length,
      itemBuilder: (context, index) {
        final imageUrl = privateImages[index]!;
        return GestureDetector(
          onTap: () => _showImageDialog(imageUrl),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey[300]!),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                imageUrl,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return Container(
                    color: Colors.grey[200],
                    child: const Center(
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  );
                },
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    color: Colors.grey[200],
                    child: const Icon(Icons.broken_image, color: Colors.grey),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  // Build typing indicator widget
  Widget _buildTypingIndicator() {
    final chatState = ref.watch(chatProvider);
    final now = DateTime.now();
    final typingIndicators = chatState.typingIndicators.values
        .where(
          (indicator) =>
              indicator.userId == widget.user.id &&
              indicator.isTyping &&
              now.difference(indicator.timestamp).inSeconds <
                  5, // Only show if less than 5 seconds old
        )
        .toList();

    print(
      'ChatScreen: _buildTypingIndicator - all typing indicators: ${chatState.typingIndicators}',
    );
    print(
      'ChatScreen: _buildTypingIndicator - filtered indicators for user ${widget.user.id}: $typingIndicators',
    );

    if (typingIndicators.isEmpty) {
      return const SizedBox.shrink();
    }

    // Start typing animation when typing indicator is shown
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_typingAnimationController.isAnimating) {
        _typingAnimationController.repeat(reverse: true);
      }
    });

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Animated typing dots
          AnimatedBuilder(
            animation: _typingAnimation,
            builder: (context, child) {
              return Row(
                children: List.generate(3, (index) {
                  final delay = index * 0.2;
                  final animationValue = (_typingAnimation.value - delay).clamp(
                    0.0,
                    1.0,
                  );
                  final opacity = (animationValue * 2 - 1).abs();

                  return Container(
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: Colors.grey[600]?.withOpacity(opacity),
                      shape: BoxShape.circle,
                    ),
                  );
                }),
              );
            },
          ),
          const SizedBox(width: 8),
          Text(
            '${widget.user.nickname ?? widget.user.name} جاري الكتابة...',
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 14,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }

  // Show image in full screen dialog
  void _showImageDialog(String imageUrl) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.black,
        child: Stack(
          children: [
            Center(
              child: InteractiveViewer(
                child: Image.network(
                  imageUrl,
                  fit: BoxFit.contain,
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return const Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    );
                  },
                  errorBuilder: (context, error, stackTrace) {
                    return const Center(
                      child: Icon(
                        Icons.broken_image,
                        color: Colors.white,
                        size: 64,
                      ),
                    );
                  },
                ),
              ),
            ),
            Positioned(
              top: 40,
              right: 20,
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.white, size: 30),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Listen to privacy settings updates
    ref.listen(privacySettingsUpdatesProvider, (previous, next) {
      print('ChatScreen: Privacy settings updates changed: $next');
      if (mounted) {
        setState(() {});
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: widget.user.isOnline
                  ? Colors.green
                  : Colors.grey,
              child: widget.user.profileImage != null
                  ? ClipOval(
                      child: Image.network(
                        ApiService.buildImageUrl(widget.user.profileImage!),
                        width: 32,
                        height: 32,
                        fit: BoxFit.cover,
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return Container(
                            width: 32,
                            height: 32,
                            color: widget.user.isOnline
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
                            width: 32,
                            height: 32,
                            color: widget.user.isOnline
                                ? Colors.green
                                : Colors.grey,
                            child: Center(
                              child: Text(
                                (widget.user.nickname ?? widget.user.name)
                                    .substring(0, 1)
                                    .toUpperCase(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    )
                  : Text(
                      (widget.user.nickname ?? widget.user.name)
                          .substring(0, 1)
                          .toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.user.nickname ?? widget.user.name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    widget.user.isOnline ? 'متصل' : 'غير متصل',
                    style: TextStyle(
                      fontSize: 12,
                      color: widget.user.isOnline ? Colors.green : Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          // Privacy settings in header
          PrivacyHeaderWidget(user: widget.user),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refreshMessages,
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: (value) {
              if (value == 'block_user') {
                _showBlockUserDialog(context);
              } else if (value == 'delete_conversation') {
                _showDeleteConversationDialog(context);
              }
            },
            itemBuilder: (BuildContext context) => [
              const PopupMenuItem<String>(
                value: 'block_user',
                child: Row(
                  children: [
                    Icon(Icons.block, color: Colors.orange),
                    SizedBox(width: 8),
                    Text('حظر المستخدم'),
                  ],
                ),
              ),
              const PopupMenuItem<String>(
                value: 'delete_conversation',
                child: Row(
                  children: [
                    Icon(Icons.delete_forever, color: Colors.red),
                    SizedBox(width: 8),
                    Text('حذف المحادثة'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: Consumer(
        builder: (context, ref, child) {
          final chatState = ref.watch(chatProvider);

          if (chatState.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (chatState.error != null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 64, color: Colors.red),
                  const SizedBox(height: 16),
                  Text(chatState.error!, textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      ref.read(chatProvider.notifier).clearError();
                      _loadConversation();
                    },
                    child: const Text('إعادة المحاولة'),
                  ),
                ],
              ),
            );
          }

          return Column(
            children: [
              // Private Images Section (if permission granted)
              if (_shouldShowPrivateImages()) _buildPrivateImagesSection(),
              // Typing Indicator
              _buildTypingIndicator(),
              Expanded(
                child: ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: chatState.messages.length,
                  itemBuilder: (context, index) {
                    final message = chatState.messages[index];
                    final isMe = message.senderId == chatState.currentUserId;

                    print(
                      'ChatScreen: Message ${message.id}: senderId=${message.senderId}, currentUserId=${chatState.currentUserId}, isMe=$isMe',
                    );
                    print(
                      'ChatScreen: Message sender: ${message.sender?.name}, receiver: ${message.receiver?.name}',
                    );
                    print(
                      'ChatScreen: Message status: ${message.status}, isEdited: ${message.isEdited}',
                    );
                    print(
                      'ChatScreen: ChatState currentUserId: ${chatState.currentUserId}, currentUser from provider: ${ref.read(currentUserProvider)?.id}',
                    );

                    return TweenAnimationBuilder<double>(
                      duration: const Duration(milliseconds: 300),
                      tween: Tween(begin: 0.0, end: 1.0),
                      builder: (context, value, child) {
                        return Transform.scale(
                          scale: value,
                          child: Opacity(
                            opacity: value,
                            child: Transform.translate(
                              offset: Offset(0, (1 - value) * 20),
                              child: Align(
                                alignment: isMe
                                    ? Alignment.centerRight
                                    : Alignment.centerLeft,
                                child: GestureDetector(
                                  onLongPress: () => _showMessageOptions(
                                    context,
                                    message,
                                    isMe,
                                  ),
                                  child: Container(
                                    margin: const EdgeInsets.symmetric(
                                      vertical: 4,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      gradient: isMe
                                          ? LinearGradient(
                                              colors: [
                                                Colors.blue,
                                                Colors.blue[700]!,
                                              ],
                                              begin: Alignment.topLeft,
                                              end: Alignment.bottomRight,
                                            )
                                          : null,
                                      color: isMe ? null : Colors.grey[300],
                                      borderRadius: BorderRadius.circular(20),
                                      boxShadow: [
                                        BoxShadow(
                                          color: isMe
                                              ? Colors.blue.withOpacity(0.3)
                                              : Colors.black.withOpacity(0.1),
                                          blurRadius: isMe ? 8 : 4,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        // Sender name (only for received messages)
                                        if (!isMe &&
                                            message.sender != null) ...[
                                          Text(
                                            message.sender!.nickname ??
                                                message.sender!.name,
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.blue[700],
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                        ],
                                        // Message content
                                        Text(
                                          message.message,
                                          style: TextStyle(
                                            color: isMe
                                                ? Colors.white
                                                : Colors.black,
                                            fontSize: 16,
                                          ),
                                        ),
                                        if (message.isEdited) ...[
                                          const SizedBox(height: 2),
                                          Text(
                                            'تم التعديل',
                                            style: TextStyle(
                                              fontSize: 10,
                                              color: isMe
                                                  ? Colors.white70
                                                  : Colors.grey[600],
                                              fontStyle: FontStyle.italic,
                                            ),
                                          ),
                                        ],
                                        const SizedBox(height: 4),
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              _formatTime(message.createdAt),
                                              style: TextStyle(
                                                fontSize: 10,
                                                color: isMe
                                                    ? Colors.white70
                                                    : Colors.grey[600],
                                              ),
                                            ),
                                            if (isMe) ...[
                                              const SizedBox(width: 4),
                                              _buildMessageStatus(
                                                message.status,
                                              ),
                                            ],
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.2),
                      spreadRadius: 1,
                      blurRadius: 5,
                      offset: const Offset(0, -3),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _messageController,
                        maxLines: null,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _sendMessage(),
                        onTap: () {
                          print('ChatScreen: TextField tapped');
                        },
                        decoration: InputDecoration(
                          hintText: 'اكتب رسالة...',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(25),
                            borderSide: BorderSide.none,
                          ),
                          filled: true,
                          fillColor: Colors.grey[100],
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          suffixIcon: _isSending
                              ? AnimatedBuilder(
                                  animation: _typingAnimation,
                                  builder: (context, child) {
                                    return Opacity(
                                      opacity: _typingAnimation.value,
                                      child: const Icon(
                                        Icons.more_horiz,
                                        color: Colors.blue,
                                      ),
                                    );
                                  },
                                )
                              : null,
                        ),
                        onChanged: (text) {
                          print(
                            'ChatScreen: TextField onChanged called with text: "$text"',
                          );
                          if (text.isNotEmpty) {
                            print(
                              'ChatScreen: Text is not empty, calling _startTyping',
                            );
                            _startTyping();
                          } else {
                            print(
                              'ChatScreen: Text is empty, calling _stopTyping',
                            );
                            _stopTyping();
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      child: FloatingActionButton(
                        onPressed: _isSending ? null : _sendMessage,
                        mini: true,
                        backgroundColor: _isSending ? Colors.grey : Colors.blue,
                        child: _isSending
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    Colors.white,
                                  ),
                                ),
                              )
                            : const Icon(Icons.send, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showMessageOptions(BuildContext context, Message message, bool isMe) {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Show edit option only for my messages
              if (isMe) ...[
                ListTile(
                  leading: const Icon(Icons.edit, color: Colors.blue),
                  title: const Text('تعديل الرسالة'),
                  onTap: () {
                    Navigator.pop(context);
                    _showEditMessageDialog(context, message);
                  },
                ),
                const Divider(),
              ],

              // Delete for everyone option (only for my messages)
              if (isMe) ...[
                ListTile(
                  leading: const Icon(Icons.delete_forever, color: Colors.red),
                  title: const Text('حذف للجميع'),
                  onTap: () {
                    Navigator.pop(context);
                    _deleteMessageForEveryone(context, message);
                  },
                ),
              ],

              const SizedBox(height: 16),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('إلغاء'),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showEditMessageDialog(BuildContext context, Message message) {
    final TextEditingController editController = TextEditingController(
      text: message.message,
    );

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('تعديل الرسالة'),
          content: TextField(
            controller: editController,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: 'اكتب الرسالة الجديدة...',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (editController.text.trim().isNotEmpty) {
                  Navigator.pop(context);
                  await _editMessage(
                    context,
                    message,
                    editController.text.trim(),
                  );
                }
              },
              child: const Text('حفظ'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _editMessage(
    BuildContext context,
    Message message,
    String newMessage,
  ) async {
    try {
      final success = await ApiService.instance.editMessage(
        message.id.toString(),
        newMessage,
      );

      if (success) {
        // Refresh messages to show the updated message
        _refreshMessages();

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم تعديل الرسالة بنجاح'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('فشل في تعديل الرسالة'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _deleteMessageForEveryone(
    BuildContext context,
    Message message,
  ) async {
    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('تأكيد الحذف'),
          content: const Text(
            'هل أنت متأكد من حذف هذه الرسالة للجميع؟ لا يمكن التراجع عن هذا الإجراء.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: const Text(
                'حذف للجميع',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      try {
        final success = await ApiService.instance.deleteMessageForEveryone(
          message.id.toString(),
        );

        if (success) {
          // Refresh messages to hide the deleted message
          _refreshMessages();

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('تم حذف الرسالة للجميع'),
              backgroundColor: Colors.green,
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('فشل في حذف الرسالة'),
              backgroundColor: Colors.red,
            ),
          );
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _showBlockUserDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('حظر المستخدم'),
          content: Text(
            'هل أنت متأكد من حظر ${widget.user.name}؟\n\nسيتم منع هذا المستخدم من:\n• إرسال رسائل لك\n• رؤيتك في قائمة المستخدمين\n• رؤيتك على الخريطة',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(context);
                await _blockUser(context);
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
              child: const Text(
                'حظر المستخدم',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showDeleteConversationDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('حذف المحادثة'),
          content: const Text(
            'هل أنت متأكد من حذف جميع الرسائل في هذه المحادثة؟\n\nهذا الإجراء لا يمكن التراجع عنه وسيتم حذف جميع الرسائل نهائياً من قاعدة البيانات.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(context);
                await _deleteConversation(context);
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: const Text(
                'حذف المحادثة',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _blockUser(BuildContext context) async {
    try {
      final success = await ApiService.instance.blockUser(
        widget.user.id.toString(),
      );

      if (success) {
        // Navigate back to chat list since user is blocked
        Navigator.pop(context);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('تم حظر ${widget.user.name} بنجاح'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('فشل في حظر المستخدم'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _deleteConversation(BuildContext context) async {
    try {
      final success = await ApiService.instance.deleteConversation(
        widget.user.id.toString(),
      );

      if (success) {
        // Navigate back to chat list since conversation is deleted
        Navigator.pop(context);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم حذف المحادثة بنجاح'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('فشل في حذف المحادثة'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red),
      );
    }
  }
}
