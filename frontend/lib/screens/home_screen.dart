import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/riverpod/providers.dart';
import '../services/auto_refresh_service.dart';
import '../services/notification_service.dart';
import '../services/api_service.dart';
import '../models/product.dart';
import 'working_map_screen.dart';
import 'users_list_screen.dart';
import 'chat_list_screen.dart';
import 'profile_screen.dart';
import 'services_products_screen.dart';
import 'login_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _currentIndex = 0;
  ProductType? _selectedProductType;
  bool _isLoggingOut = false;

  List<Widget> get _screens => [
    const WorkingMapScreen(),
    const UsersListScreen(),
    const ChatListScreen(),
    ServicesProductsScreen(initialFilter: _selectedProductType),
    ProfileScreen(onLogout: _handleLogout),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeApp();
    });
  }

  @override
  void dispose() {
    // Stop auto refresh when leaving the app
    AutoRefreshService().stopAutoRefresh();
    super.dispose();
  }

  Future<void> _initializeApp() async {
    // Initialize notifications
    await NotificationService().initialize();

    // Initialize auth
    // Note: initialize method needs to be implemented in AuthNotifier
    // await ref.read(authProvider.notifier).initialize();

    final authState = ref.read(authProvider);
    final isAuthenticated = authState.currentUser != null;
    final currentUser = authState.currentUser;

    if (isAuthenticated && currentUser != null) {
      print('HomeScreen: User is authenticated, initializing app...');

      // Connect to WebSocket for real-time chat
      final token = ApiService.instance.token;
      print('HomeScreen: Token available: ${token != null}');
      if (token != null) {
        print(
          'HomeScreen: Connecting to WebSocket with token and userId: ${currentUser.id}',
        );
        await ref
            .read(chatProvider.notifier)
            .connectWebSocket(token: token, userId: currentUser.id);
        print('HomeScreen: WebSocket connected successfully');
      } else {
        print('HomeScreen: No token available, skipping WebSocket connection');
      }

      // Load conversations
      await ref.read(chatProvider.notifier).loadConversations();

      // Mark all messages as delivered when user opens the app (only if user is actually online)
      await _markAllMessagesAsDelivered();

      // Load user's saved location first
      await ref.read(locationProvider.notifier).getCurrentLocation();

      // Load nearby users
      await ref.read(locationProvider.notifier).loadNearbyUsers();

      // Start auto refresh service
      // Note: AutoRefreshService needs to be updated to work with Riverpod
      // AutoRefreshService().startAutoRefresh(
      //   locationProvider: ref.read(locationProvider.notifier),
      //   chatProvider: ref.read(chatProvider.notifier),
      //   authProvider: ref.read(authProvider.notifier),
      // );
    } else {
      print('HomeScreen: User not authenticated, skipping app initialization');
    }
  }

  Future<void> _markAllMessagesAsDelivered() async {
    try {
      // Get all conversations and mark messages as delivered for each contact
      // Only mark as delivered if we have an active internet connection
      final conversations = ref.read(conversationsProvider);
      for (final conversation in conversations) {
        // Note: markMessagesAsDelivered method was removed from ChatProvider
        // This functionality can be implemented later if needed
        print('Conversation: ${conversation['user']['name']}');
      }
    } catch (e) {
      print('Error marking messages as delivered: $e');
    }
  }

  Future<void> _handleLogout() async {
    if (_isLoggingOut) return;

    setState(() {
      _isLoggingOut = true;
    });

    try {
      print('HomeScreen: Starting logout...');
      await ref.read(authProvider.notifier).logout();
      print('HomeScreen: Logout completed');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم تسجيل الخروج بنجاح'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      }

      // Navigate directly to LoginScreen
      print('HomeScreen: Logout completed, navigating to LoginScreen');
      Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => const LoginScreen()),
        (route) => false,
      );
    } catch (e) {
      print('HomeScreen: Logout error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('خطأ في تسجيل الخروج: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoggingOut = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final currentUser = authState.currentUser;

    print('HomeScreen: Building with currentUser: ${currentUser?.name}');

    // If user is not authenticated, navigate back to login
    if (currentUser == null) {
      print('HomeScreen: User not authenticated, navigating to login');
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
            MaterialPageRoute(builder: (context) => const LoginScreen()),
            (route) => false,
          );
        }
      });
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      body: _screens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.map), label: 'الخريطة'),
          BottomNavigationBarItem(
            icon: Icon(Icons.people),
            label: 'المستخدمين',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.chat), label: 'المحادثات'),
          BottomNavigationBarItem(icon: Icon(Icons.store), label: 'الخدمات'),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'الملف الشخصي',
          ),
        ],
      ),
    );
  }

  // دالة لتغيير التبويب المحدد
  void setSelectedIndex(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  // دالة لتحديد نوع المنتج المطلوب للتصفية
  void setSelectedProductType(ProductType? type) {
    setState(() {
      _selectedProductType = type;
    });
  }
}
