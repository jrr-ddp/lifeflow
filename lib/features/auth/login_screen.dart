import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app.dart';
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
        (Color(0xFF34D399), Color(0xFF059669)), // green
      ),
      (
        Icons.receipt_long_rounded,
        'Bills & tasks',
        'Reminders before anything is due',
        (Color(0xFFFBBF24), Color(0xFFD97706)), // amber
      ),
      (
        Icons.build_rounded,
        'Services',
        'Car, AC, home — never miss a service',
        (Color(0xFF38BDF8), Color(0xFF0284C7)), // sky
      ),
    ];
    final c = AuthColors.of(context);
    final note = c.dark ? c.fgA(0.75) : c.muted;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AuthColors.of(context).overlay,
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
                                const SizedBox(height: 8),
                                const EntranceMotion(
                                  style: EntranceStyle.pop,
                                  child: _LogoCard(),
                                ),
                                const SizedBox(height: 22),
                                const EntranceMotion(
                                  index: 1,
                                  child: _Wordmark(),
                                ),
                                const SizedBox(height: 26),
                                for (var i = 0; i < features.length; i++)
                                  EntranceMotion(
                                    index: i + 2,
                                    style: EntranceStyle.fromRight,
                                    child: _FeatureRow(
                                      icon: features[i].$1,
                                      title: features[i].$2,
                                      text: features[i].$3,
                                      color: c.dark
                                          ? features[i].$4.$1
                                          : features[i].$4.$2,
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
                                        color: note,
                                      ),
                                      const SizedBox(width: 6),
                                      Flexible(
                                        child: Text(
                                          'Your data stays on your phone, protected by a PIN.',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            color: note,
                                            fontSize: 12.5,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 14),
                                  AuthPrimaryButton(
                                    label: 'Get Started',
                                    trailingIcon: Icons.arrow_forward_rounded,
                                    loading: _loading,
                                    onPressed: _continue,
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

/// The app icon in a thin rainbow frame (logo colours), with a soft purple
/// glow behind it.
class _LogoCard extends StatelessWidget {
  const _LogoCard();

  @override
  Widget build(BuildContext context) {
    final glow = AuthColors.of(context).glow;
    const size = 112.0;
    const ring = 3.0;
    return Container(
      padding: const EdgeInsets.all(ring),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(34 + ring),
        gradient: const SweepGradient(
          colors: [...AppBrand.rainbow, Color(0xFF3FBF3F)],
        ),
        boxShadow: [
          // Even glow all round (no offset), purple close, blue wider.
          BoxShadow(
            color: const Color(0xFF7C3AED).withValues(alpha: glow * 0.45),
            blurRadius: 36,
          ),
          BoxShadow(
            color: const Color(0xFF2563EB).withValues(alpha: glow * 0.25),
            blurRadius: 70,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(34),
        child: Image.asset(
          AppBrand.appIconAsset,
          width: size,
          height: size,
          fit: BoxFit.cover,
          excludeFromSemantics: true,
        ),
      ),
    );
  }
}

/// "LifeFlow" in the logo's rainbow, byline and one-line promise.
class _Wordmark extends StatelessWidget {
  const _Wordmark();

  @override
  Widget build(BuildContext context) {
    final c = AuthColors.of(context);
    return Column(
      children: [
        ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: AppBrand.nameGradient.createShader,
          child: const Text(
            AppBrand.name,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: 38,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.6,
              height: 1.1,
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          AppBrand.byline,
          style: TextStyle(
            color: c.dark ? c.fgA(0.65) : c.muted,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'Money, bills, tasks and everything you own — in one private app.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: c.dark ? c.fgA(0.85) : c.fg.withValues(alpha: 0.80),
            fontSize: 15,
            height: 1.45,
          ),
        ),
      ],
    );
  }
}

class _FeatureRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String text;
  final Color color;

  const _FeatureRow({
    required this.icon,
    required this.title,
    required this.text,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final c = AuthColors.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.surfaceBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: color.withValues(alpha: 0.30)),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: c.fg,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(text, style: TextStyle(color: c.muted, fontSize: 12.5)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
