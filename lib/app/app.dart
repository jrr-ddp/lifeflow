import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../features/auth/login_screen.dart';
import '../features/main_navigation.dart';
import '../data/repositories/auth_repository.dart';
//import 'theme/app_theme.dart';
import 'theme/theme_provider.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';

// Check if user is logged in
final isLoggedInProvider = FutureProvider<bool>((ref) async {
  return await AuthRepository().isLoggedIn();
});

class LifeFlowApp extends ConsumerWidget {
  const LifeFlowApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeProvider);
    final isLoggedInAsync = ref.watch(isLoggedInProvider);

    return MaterialApp(
      title: 'LifeFlow',
      debugShowCheckedModeBanner: false,

      // Theme configuration
      theme: LifeFlowTheme.lightTheme,
      darkTheme: LifeFlowTheme.darkTheme,
      themeMode: themeMode,

      // theme: AppTheme.lightTheme,
      // darkTheme: AppTheme.darkTheme,
      // themeMode: themeMode,
      home: isLoggedInAsync.when(
        data: (isLoggedIn) {
          return isLoggedIn ? const MainNavigation() : const LoginScreen();
        },
        loading: () =>
            const Scaffold(body: Center(child: CircularProgressIndicator())),
        error: (_, __) => const LoginScreen(),
      ),
    );
  }
}
