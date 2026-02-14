import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../features/auth/login_screen.dart';
import '../features/main_navigation.dart';
import '../data/repositories/auth_repository.dart';
import 'theme/theme.dart';

// Provider to check login status
final isLoggedInProvider = FutureProvider<bool>((ref) async {
  final authRepo = AuthRepository();
  return await authRepo.isLoggedIn();
});

class LifeFlowApp extends ConsumerWidget {
  const LifeFlowApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isLoggedInAsync = ref.watch(isLoggedInProvider);

    return MaterialApp(
      title: 'LifeFlow',
      theme: buildAppTheme(),
      home: isLoggedInAsync.when(
        data: (isLoggedIn) {
          return isLoggedIn ? const MainNavigation() : const LoginScreen();
        },
        loading: () =>
            const Scaffold(body: Center(child: CircularProgressIndicator())),
        error: (error, stack) =>
            Scaffold(body: Center(child: Text('Error: $error'))),
      ),
      routes: {
        '/login': (context) => const LoginScreen(),
        '/main': (context) => const MainNavigation(),
      },
    );
  }
}
