import '../core/branding/app_brand.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeflow/app/theme/themed_splash_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/main_navigation.dart';
import '../features/paywall/upgrade_screen.dart';
import '../data/repositories/auth_repository.dart';
import 'navigator_key.dart';
import 'theme/theme_provider.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';

// Check if user is logged in
final isLoggedInProvider = FutureProvider<bool>((ref) async {
  return await AuthRepository().isLoggedIn();
});

//  Track if splash has been shown
final splashShownProvider = StateProvider<bool>((ref) => false);

class LifeFlowApp extends ConsumerWidget {
  const LifeFlowApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeProvider);
    final isLoggedInAsync = ref.watch(isLoggedInProvider);
    final splashShown = ref.watch(splashShownProvider);

    return MaterialApp(
      navigatorKey: rootNavigatorKey,
      title: AppBrand.fullName,
      debugShowCheckedModeBanner: false,

      // Theme configuration
      theme: LifeFlowTheme.lightTheme,
      darkTheme: LifeFlowTheme.darkTheme,
      themeMode: themeMode,

      onGenerateRoute: (settings) {
        if (settings.name == '/upgrade') {
          return MaterialPageRoute(
            builder: (_) => const UpgradeScreen(),
            fullscreenDialog: true,
          );
        }
        return null;
      },

      home: isLoggedInAsync.when(
        data: (isLoggedIn) {
          //  Show splash ONLY on first load
          if (!splashShown) {
            // Schedule splash completion after 2 seconds
            Future.delayed(const Duration(milliseconds: 2000), () {
              if (context.mounted) {
                ref.read(splashShownProvider.notifier).state = true;
              }
            });
            return const ThemedSplashScreen();
          }

          // After splash has been shown, navigate to appropriate screen
          return isLoggedIn ? const MainNavigation() : const LoginScreen();
        },

        //  CRITICAL: Show splash while loading auth status
        // This prevents showing a separate loading screen
        loading: () => const ThemedSplashScreen(),

        //  On error, mark splash as shown and go to login
        error: (_, e) {
          Future.microtask(() {
            if (context.mounted) {
              ref.read(splashShownProvider.notifier).state = true;
            }
          });
          return const LoginScreen();
        },
      ),
    );
  }
}
