import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app.dart';
import '../../app/theme/lifeflow_theme.dart';
import '../../core/branding/app_brand.dart';
import '../../core/widgets/motion.dart';
import '../../data/repositories/auth_repository.dart';
import '../../services/security/app_lock_service.dart';
import '../../services/security/secure_storage_service.dart';
import 'pin_setup_screen.dart';
import 'pin_verification_screen.dart';
import 'widgets/auth_widgets.dart';

/// Welcome / Get Started.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  bool _loading = false;
  final _storage = SecureStorageService.instance;

  Future<void> _continue() async {
    HapticFeedback.mediumImpact();
    setState(() => _loading = true);
    try {
      // A fresh login must always pass the PIN screen, even if an earlier
      // session in this process was unlocked before logging out.
      AppLockService.instance.sessionUnlocked = false;
      await AuthRepository().login();
      ref.invalidate(isLoggedInProvider);

      if (!mounted) return;
      final isPinSetup = await _storage.isPinSetup();
      if (!mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (context) => isPinSetup
              ? const PinVerificationScreen()
              : const PinSetupScreen(),
        ),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not start: $e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const features = [
      (
        Icons.account_balance_wallet_rounded,
        'Money',
        'Income, expenses, accounts and reports',
      ),
      (
        Icons.receipt_long_rounded,
        'Bills & tasks',
        'Reminders before anything is due',
      ),
      (Icons.build_rounded, 'Services', 'Car, AC, home — never miss a service'),
    ];
    final white85 = Colors.white.withValues(alpha: 0.85);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: AuthBackground(
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              children: [
                                const SizedBox(height: 12),
                                EntranceMotion(
                                  style: EntranceStyle.pop,
                                  child: Container(
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(32),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(
                                            alpha: 0.18,
                                          ),
                                          blurRadius: 30,
                                          offset: const Offset(0, 14),
                                        ),
                                      ],
                                    ),
                                    child: Image.asset(
                                      AppBrand.logoAsset,
                                      width: 84,
                                      height: 84,
                                      excludeFromSemantics: true,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 22),
                                const EntranceMotion(
                                  index: 1,
                                  child: AuthHeading(
                                    title: AppBrand.name,
                                    subtitle:
                                        'Manage your money, tasks & life — in one calm place.',
                                  ),
                                ),
                                const SizedBox(height: 28),
                                for (var i = 0; i < features.length; i++)
                                  EntranceMotion(
                                    index: i + 2,
                                    style: EntranceStyle.fromRight,
                                    child: _FeatureRow(
                                      icon: features[i].$1,
                                      title: features[i].$2,
                                      text: features[i].$3,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 24),
                            EntranceMotion(
                              index: 5,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.lock_outline_rounded,
                                        size: 15,
                                        color: white85,
                                      ),
                                      const SizedBox(width: 6),
                                      Flexible(
                                        child: Text(
                                          'Your data stays on your phone, protected by a PIN.',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            color: white85,
                                            fontSize: 12.5,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 14),
                                  FilledButton(
                                    onPressed: _loading ? null : _continue,
                                    style: FilledButton.styleFrom(
                                      backgroundColor: Colors.white,
                                      foregroundColor:
                                          LifeFlowPalette.brandStartOf(context),
                                      disabledBackgroundColor: Colors.white
                                          .withValues(alpha: 0.6),
                                      minimumSize: const Size.fromHeight(56),
                                      textStyle: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    child: _loading
                                        ? SizedBox(
                                            height: 20,
                                            width: 20,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2.4,
                                              color:
                                                  LifeFlowPalette.brandStartOf(
                                                    context,
                                                  ),
                                            ),
                                          )
                                        : const Text('Get Started'),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String text;

  const _FeatureRow({
    required this.icon,
    required this.title,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: Colors.white, size: 21),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  text,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.80),
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
