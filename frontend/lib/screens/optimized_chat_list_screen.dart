import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/optimized_chat_provider.dart';
import '../providers/auth_provider.dart';
import '../models/user.dart';
import 'chat_screen.dart';

class OptimizedChatListScreen extends StatefulWidget {
  const OptimizedChatListScreen({Key? key}) : super(key: key);

  @override
  State<OptimizedChatListScreen> createState() =>
      _OptimizedChatListScreenState();
}

class _OptimizedChatListScreenState extends State<OptimizedChatListScreen> {
  @override
  void initState() {
    super.initState();
    _initializeChatProvider();
  }

  Future<void> _initializeChatProvider() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final chatProvider = Provider.of<OptimizedChatProvider>(
      context,
      listen: false,
    );

    if (authProvider.currentUser != null && authProvider.token != null) {
      await chatProvider.initialize(
        token: authProvider.token!,
        userId: authProvider.currentUser!.id,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('المحادثات'),
        actions: [
          Consumer<OptimizedChatProvider>(
            builder: (context, chatProvider, child) {
              return IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: chatProvider.isLoading
                    ? null
                    : () {
                        chatProvider.refreshConversations();
                      },
              );
            },
          ),
        ],
      ),
      body: Consumer<OptimizedChatProvider>(
        builder: (context, chatProvider, child) {
          if (chatProvider.isLoading && chatProvider.conversations.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (chatProvider.error != null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 64, color: Colors.red[300]),
                  const SizedBox(height: 16),
                  Text(
                    chatProvider.error!,
                    style: const TextStyle(fontSize: 16),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      chatProvider.clearError();
                      _initializeChatProvider();
                    },
                    child: const Text('إعادة المحاولة'),
                  ),
                ],
              ),
            );
          }

          if (chatProvider.conversations.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.chat_bubble_outline, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    'لا توجد محادثات بعد',
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'ابدأ محادثة جديدة مع الأصدقاء القريبين',
                    style: TextStyle(fontSize: 14, color: Colors.grey),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () async {
              await chatProvider.refreshAll();
            },
            child: ListView.builder(
              itemCount: chatProvider.conversations.length,
              itemBuilder: (context, index) {
                final conversation = chatProvider.conversations[index];
                final user = conversation['user'] as Map<String, dynamic>;
                final latestMessage = conversation['latest_message'];
                final unreadCount = conversation['unread_count'] as int? ?? 0;
                final isTyping = chatProvider.isUserTyping(user['id']);

                return ListTile(
                  leading: CircleAvatar(
                    backgroundImage: user['profile_image'] != null
                        ? NetworkImage(user['profile_image'])
                        : null,
                    child: user['profile_image'] == null
                        ? Text(
                            (user['name'] as String? ?? 'U')[0].toUpperCase(),
                          )
                        : null,
                  ),
                  title: Row(
                    children: [
                      Expanded(
                        child: Text(
                          user['nickname'] ?? user['name'] ?? 'مستخدم مجهول',
                          style: TextStyle(
                            fontWeight: unreadCount > 0
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                      ),
                      if (isTyping)
                        const Icon(Icons.edit, size: 16, color: Colors.blue),
                    ],
                  ),
                  subtitle: isTyping
                      ? const Text(
                          'يكتب...',
                          style: TextStyle(
                            color: Colors.blue,
                            fontStyle: FontStyle.italic,
                          ),
                        )
                      : Text(
                          latestMessage?['content'] ?? 'لا توجد رسائل',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: unreadCount > 0
                                ? FontWeight.w500
                                : FontWeight.normal,
                            color: unreadCount > 0
                                ? Colors.black87
                                : Colors.grey[600],
                          ),
                        ),
                  trailing: unreadCount > 0
                      ? Container(
                          padding: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(
                            color: Colors.blue,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            unreadCount > 99 ? '99+' : unreadCount.toString(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        )
                      : null,
                  onTap: () async {
                    // Mark conversation as read before opening
                    if (unreadCount > 0) {
                      await chatProvider.markConversationAsRead(user['id']);
                    }

                    // Navigate to chat screen
                    if (mounted) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              ChatScreen(user: User.fromJson(user)),
                        ),
                      );
                    }
                  },
                );
              },
            ),
          );
        },
      ),
    );
  }
}
