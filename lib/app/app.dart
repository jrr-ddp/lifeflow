import '../core/branding/app_brand.dart';
import '../core/widgets/keyboard_dismiss.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeflow/app/theme/themed_splash_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/pin_setup_screen.dart';
import '../features/auth/pin_verification_screen.dart';
import '../services/security/app_lock_service.dart';
import '../services/security/secure_storage_service.dart';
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

// Whether a PIN exists. Re-evaluated whenever the login state changes.
final pinSetupProvider = FutureProvider<bool>((ref) async {
  await ref.watch(isLoggedInProvider.future);
  return SecureStorageService.instance.isPinSetup();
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

      // Locks the app when it returns from the background after the
      // auto-lock timeout (Settings → Security → Auto-lock).
      // KeyboardDismiss: tap outside a field to close the keyboard, and let
      // go of the field when the keyboard is closed some other way.
      // Text grows with the phone's font size, but at most 1.3×: Android's
      // largest setting is about 2×, which squeezes names to "Fo…" and
      // wraps dates on small phones. Screens are tested up to 1.5×.
      builder: (context, child) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: KeyboardDismiss(
          child: AppLockObserver(child: child ?? const SizedBox.shrink()),
        ),
      ),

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

          if (!isLoggedIn) return const LoginScreen();

          // Logged in: the user stays logged in, but the app is locked on
          // every start. Ask for the PIN (or to create one, if setup was
          // interrupted) before showing any data.
          return ref
              .watch(pinSetupProvider)
              .when(
                data: (hasPin) {
                  if (!hasPin) return const PinSetupScreen();
                  if (!AppLockService.instance.sessionUnlocked) {
                    return const PinVerificationScreen();
                  }
                  return const MainNavigation();
                },
                loading: () => const ThemedSplashScreen(),
                // Fail closed: never show data if the PIN state can't be read.
                error: (_, _) => const PinVerificationScreen(),
              );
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
