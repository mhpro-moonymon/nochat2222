import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/riverpod/providers.dart';
import '../screens/login_screen.dart';
import '../screens/home_screen.dart';
import '../screens/offline_screen.dart';

class AuthWrapper extends ConsumerWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final isAuthenticated = authState.currentUser != null;

    print(
      'AuthWrapper: Auth state - isLoading: ${authState.isLoading}, isAuthenticated: $isAuthenticated, currentUser: ${authState.currentUser?.name}',
    );
    print(
      'AuthWrapper: AuthState details - currentUser: ${authState.currentUser}, error: ${authState.error}, isOffline: ${authState.isOffline}',
    );
    print('AuthWrapper: Building at ${DateTime.now()}');
    print('AuthWrapper: AuthState hash: ${authState.hashCode}');

    // Show loading screen while checking authentication
    if (authState.isLoading) {
      print('AuthWrapper: Showing loading screen');
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    // Show login screen if not authenticated
    if (!isAuthenticated) {
      print('AuthWrapper: User not authenticated, showing login screen');
      print(
        'AuthWrapper: currentUser is null: ${authState.currentUser == null}',
      );
      return const LoginScreen();
    }

    // Show offline screen if user is offline
    if (authState.isOffline) {
      print('AuthWrapper: User is offline, showing offline screen');
      return const OfflineScreen();
    }

    // Show home screen if authenticated and online
    print('AuthWrapper: User is authenticated and online, showing home screen');
    return const HomeScreen();
  }
}
