import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/branding/app_brand.dart';
import '../../data/models/currency_model.dart';
import '../../services/currency_service.dart';
import '../../services/notifications/notification_service.dart';
import '../accounts/accounts_controller.dart';
import '../accounts/add_edit_account_screen.dart';
import '../auth/widgets/auth_widgets.dart';
import '../settings/help_screen.dart';
import 'currency_picker_dialog.dart';

/// First-launch setup, one full screen in the Get Started style:
/// 1 currency → 2 first account → 3 reminders (explains, then asks Android
/// for permission) → 4 you're all set. Replaces the three separate pop-ups.
class WelcomeSetupScreen extends ConsumerStatefulWidget {
  const WelcomeSetupScreen({super.key});

  /// Pref set once the setup is finished (or skipped through).
  static const firstLaunchKey = 'first_launch';
  static const currencyKey = 'has_setup_currency';

  /// Shows the setup on a brand-new install; no-op afterwards.
  static Future<void> showIfNeeded(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    if (!(prefs.getBool(firstLaunchKey) ?? true)) return;
    if (!context.mounted) return;
    await Navigator.of(context).push(
      PageRouteBuilder<void>(
        fullscreenDialog: true,
        transitionDuration: const Duration(milliseconds: 320),
        pageBuilder: (_, _, _) => const WelcomeSetupScreen(),
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  ConsumerState<WelcomeSetupScreen> createState() => _WelcomeSetupScreenState();
}

class _WelcomeSetupScreenState extends ConsumerState<WelcomeSetupScreen> {
  static const _steps = 4;
  final _pages = PageController();
  int _step = 0;

  Currency _currency = CurrencyService.instance.current;
  bool _accountAdded = false;
  bool _remindersAsked = false;
  bool _busy = false;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _go(int step) {
    HapticFeedback.selectionClick();
    setState(() => _step = step);
    _pages.animateToPage(
      step,
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _saveCurrency() async {
    setState(() => _busy = true);
    try {
      await CurrencyService.instance.setCurrency(_currency);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(WelcomeSetupScreen.currencyKey, true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (mounted) _go(1);
  }

  Future<void> _pickCurrency() async {
    final picked = await showDialog<Currency>(
      context: context,
      builder: (_) => CurrencyPickerDialog(currentSelection: _currency),
    );
    if (picked != null && mounted) setState(() => _currency = picked);
  }

  Future<void> _addAccount() async {
    final added = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const AddEditAccountScreen()),
    );
    if (added == true && mounted) {
      ref.read(accountsProvider.notifier).loadData();
      setState(() => _accountAdded = true);
      _go(2);
    }
  }

  Future<void> _turnOnReminders() async {
    setState(() => _busy = true);
    try {
      await NotificationService.instance.requestPermissions();
    } catch (_) {
      // The user can still turn reminders on later in Settings.
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _remindersAsked = true;
        });
      }
    }
    if (mounted) _go(3);
  }

  Future<void> _finish({bool openHelp = false}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(WelcomeSetupScreen.firstLaunchKey, false);
    if (!mounted) return;
    final navigator = Navigator.of(context);
    navigator.pop();
    if (openHelp) {
      navigator.push(MaterialPageRoute(builder: (_) => const HelpScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AuthColors.of(context);
    return PopScope(
      // System back goes one step back; the first step can't be left
      // without choosing a currency.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _step > 0) _go(_step - 1);
      },
      child: Scaffold(
        body: AuthBackground(
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  children: [
                    _TopBar(
                      step: _step,
                      steps: _steps,
                      onBack: _step > 0 ? () => _go(_step - 1) : null,
                    ),
                    Expanded(
                      child: PageView(
                        controller: _pages,
                        physics: const NeverScrollableScrollPhysics(),
                        children: [
                          _CurrencyStep(
                            currency: _currency,
                            busy: _busy,
                            onChange: _pickCurrency,
                            onContinue: _saveCurrency,
                          ),
                          _AccountStep(
                            added: _accountAdded,
                            onAdd: _addAccount,
                            onNext: () => _go(2),
                          ),
                          _RemindersStep(
                            busy: _busy,
                            asked: _remindersAsked,
                            onTurnOn: _turnOnReminders,
                            onNext: () => _go(3),
                          ),
                          _DoneStep(
                            onStart: _finish,
                            onGuides: () => _finish(openHelp: true),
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
    ).withAuthText(c);
  }
}

extension on Widget {
  /// Default text colour for the whole setup (theme-aware).
  Widget withAuthText(AuthColors c) => DefaultTextStyle.merge(
    style: TextStyle(color: c.fg),
    child: this,
  );
}

// ── Shared pieces ───────────────────────────────────────────────────────────

class _TopBar extends StatelessWidget {
  final int step;
  final int steps;
  final VoidCallback? onBack;

  const _TopBar({required this.step, required this.steps, this.onBack});

  @override
  Widget build(BuildContext context) {
    final c = AuthColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 20, 0),
      child: SizedBox(
        height: 48,
        child: Row(
          children: [
            AnimatedOpacity(
              duration: const Duration(milliseconds: 200),
              opacity: onBack == null ? 0 : 1,
              child: IconButton(
                tooltip: 'Back',
                color: c.fg,
                onPressed: onBack,
                icon: const Icon(Icons.arrow_back_rounded),
              ),
            ),
            const Spacer(),
            Semantics(
              label: 'Step ${step + 1} of $steps',
              excludeSemantics: true,
              child: Row(
                children: [
                  for (var i = 0; i < steps; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      margin: const EdgeInsets.only(left: 6),
                      width: i == step ? 22 : 7,
                      height: 7,
                      decoration: BoxDecoration(
                        gradient: i <= step
                            ? const LinearGradient(
                                colors: [Color(0xFF2563EB), Color(0xFF7C3AED)],
                              )
                            : null,
                        color: i <= step ? null : c.fgA(0.20),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Scrollable step body with the buttons pinned to the bottom.
class _StepLayout extends StatelessWidget {
  final List<Widget> body;
  final List<Widget> actions;

  const _StepLayout({required this.body, required this.actions});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
            child: Column(children: body),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: actions,
          ),
        ),
      ],
    );
  }
}

/// Big round badge with an icon, for each step's header.
class _StepBadge extends StatelessWidget {
  final IconData icon;
  final Color color;

  const _StepBadge({required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    final c = AuthColors.of(context);
    return Container(
      width: 84,
      height: 84,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color, Color.lerp(color, const Color(0xFF7C3AED), 0.45)!],
        ),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: c.dark ? 0.45 : 0.30),
            blurRadius: 28,
          ),
        ],
      ),
      child: Icon(icon, color: Colors.white, size: 40),
    );
  }
}

class _Point extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;

  const _Point(this.icon, this.text, this.color);

  @override
  Widget build(BuildContext context) {
    final c = AuthColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: color.withValues(alpha: c.dark ? 0.18 : 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: c.fg, fontSize: 14, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Step 1: currency ────────────────────────────────────────────────────────

class _CurrencyStep extends StatelessWidget {
  final Currency currency;
  final bool busy;
  final VoidCallback onChange;
  final VoidCallback onContinue;

  const _CurrencyStep({
    required this.currency,
    required this.busy,
    required this.onChange,
    required this.onContinue,
  });

  @override
  Widget build(BuildContext context) {
    final c = AuthColors.of(context);
    return _StepLayout(
      body: [
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Image.asset(
            AppBrand.appIconAsset,
            width: 84,
            height: 84,
            excludeFromSemantics: true,
          ),
        ),
        const SizedBox(height: 16),
        ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: AppBrand.nameGradient.createShader,
          child: const Text(
            'Welcome to LifeFlow',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          "Let's set it up in under a minute. First, your currency.",
          textAlign: TextAlign.center,
          style: TextStyle(color: c.muted, fontSize: 15, height: 1.4),
        ),
        const SizedBox(height: 28),
        // Currency card
        Material(
          color: c.surface,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: onChange,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: c.surfaceBorder),
              ),
              child: Row(
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF2563EB), Color(0xFF7C3AED)],
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Center(
                      child: currency.pngAsset != null
                          ? Image.asset(
                              currency.pngAsset!,
                              width: 28,
                              height: 28,
                              color: Colors.white,
                              colorBlendMode: BlendMode.srcIn,
                            )
                          : Text(
                              currency.symbol,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          currency.name,
                          style: TextStyle(
                            color: c.fg,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${currency.code} · ${currency.symbol}',
                          style: TextStyle(color: c.muted, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: c.fgA(c.dark ? 0.10 : 0.06),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      'Change',
                      style: TextStyle(
                        color: c.fg,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        _Point(
          Icons.add_circle_outline_rounded,
          'New entries use this currency by default',
          const Color(0xFF16A34A),
        ),
        _Point(
          Icons.swap_horiz_rounded,
          'You can still pick another currency for any entry',
          const Color(0xFF0284C7),
        ),
        _Point(
          Icons.settings_rounded,
          'Change it anytime in Settings',
          const Color(0xFF7C3AED),
        ),
      ],
      actions: [
        AuthPrimaryButton(
          label: 'Continue with ${currency.code}',
          trailingIcon: Icons.arrow_forward_rounded,
          loading: busy,
          onPressed: onContinue,
        ),
      ],
    );
  }
}

// ── Step 2: first account ───────────────────────────────────────────────────

class _AccountStep extends StatelessWidget {
  final bool added;
  final VoidCallback onAdd;
  final VoidCallback onNext;

  const _AccountStep({
    required this.added,
    required this.onAdd,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final c = AuthColors.of(context);
    return _StepLayout(
      body: [
        const SizedBox(height: 8),
        const _StepBadge(
          icon: Icons.account_balance_wallet_rounded,
          color: Color(0xFF16A34A),
        ),
        const SizedBox(height: 20),
        AuthHeading(
          title: added ? 'Account added' : 'Add your first account',
          subtitle: 'Bank, cash, card or wallet — see where your money is.',
        ),
        const SizedBox(height: 26),
        const _Point(
          Icons.account_balance_rounded,
          'Bank accounts, cash, credit cards and wallets',
          Color(0xFF16A34A),
        ),
        const _Point(
          Icons.sync_alt_rounded,
          'Move money between accounts with transfers',
          Color(0xFF0284C7),
        ),
        const _Point(
          Icons.insights_rounded,
          'Live balances and your net worth at a glance',
          Color(0xFF7C3AED),
        ),
        if (added) ...[
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.check_circle_rounded,
                color: Color(0xFF16A34A),
                size: 20,
              ),
              const SizedBox(width: 6),
              Text(
                'Saved. You can add more from Money → Accounts.',
                style: TextStyle(color: c.muted, fontSize: 13),
              ),
            ],
          ),
        ],
      ],
      actions: [
        if (added)
          AuthPrimaryButton(
            label: 'Next',
            trailingIcon: Icons.arrow_forward_rounded,
            onPressed: onNext,
          )
        else ...[
          AuthPrimaryButton(
            label: 'Add account',
            icon: Icons.add_rounded,
            onPressed: onAdd,
          ),
          const SizedBox(height: 4),
          AuthTextButton(label: 'Skip for now', onPressed: onNext),
        ],
      ],
    );
  }
}

// ── Step 3: reminders ───────────────────────────────────────────────────────

class _RemindersStep extends StatelessWidget {
  final bool busy;
  final bool asked;
  final VoidCallback onTurnOn;
  final VoidCallback onNext;

  const _RemindersStep({
    required this.busy,
    required this.asked,
    required this.onTurnOn,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final c = AuthColors.of(context);
    return _StepLayout(
      body: [
        const SizedBox(height: 8),
        const _StepBadge(
          icon: Icons.notifications_active_rounded,
          color: Color(0xFFD97706),
        ),
        const SizedBox(height: 20),
        const AuthHeading(
          title: 'Never miss a due date',
          subtitle:
              'LifeFlow reminds you before bills, tasks and services are due.',
        ),
        const SizedBox(height: 26),
        const _Point(
          Icons.receipt_long_rounded,
          'Bill reminders a few days before they are due',
          Color(0xFFD97706),
        ),
        const _Point(
          Icons.alarm_rounded,
          'Task reminders right on time',
          Color(0xFF7C3AED),
        ),
        const _Point(
          Icons.build_rounded,
          'Service reminders for your car, AC and more',
          Color(0xFF0284C7),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: c.surfaceBorder),
          ),
          child: Row(
            children: [
              Icon(Icons.info_outline_rounded, size: 18, color: c.muted),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Your phone will ask to allow notifications and alarms. '
                  'Everything stays on your phone.',
                  style: TextStyle(color: c.muted, fontSize: 12.5, height: 1.4),
                ),
              ),
            ],
          ),
        ),
      ],
      actions: [
        AuthPrimaryButton(
          label: asked ? 'Next' : 'Turn on reminders',
          icon: asked ? null : Icons.notifications_rounded,
          trailingIcon: asked ? Icons.arrow_forward_rounded : null,
          loading: busy,
          onPressed: asked ? onNext : onTurnOn,
        ),
        if (!asked) ...[
          const SizedBox(height: 4),
          AuthTextButton(label: 'Not now', onPressed: onNext),
        ],
      ],
    );
  }
}

// ── Step 4: done ────────────────────────────────────────────────────────────

class _DoneStep extends StatelessWidget {
  final VoidCallback onStart;
  final VoidCallback onGuides;

  const _DoneStep({required this.onStart, required this.onGuides});

  @override
  Widget build(BuildContext context) {
    final c = AuthColors.of(context);
    const tiles = [
      (Icons.account_balance_wallet_rounded, 'Money', Color(0xFF16A34A)),
      (Icons.receipt_long_rounded, 'Bills', Color(0xFFD97706)),
      (Icons.task_alt_rounded, 'Tasks', Color(0xFF7C3AED)),
      (Icons.build_rounded, 'Services', Color(0xFF0284C7)),
    ];
    return _StepLayout(
      body: [
        const SizedBox(height: 8),
        const _StepBadge(icon: Icons.check_rounded, color: Color(0xFF2563EB)),
        const SizedBox(height: 20),
        const AuthHeading(
          title: "You're all set",
          subtitle: 'Everything you need, one tab each at the bottom.',
        ),
        const SizedBox(height: 24),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 2.4,
          children: [
            for (final (icon, label, color) in tiles)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: c.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: c.surfaceBorder),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: c.dark ? 0.20 : 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(icon, size: 18, color: color),
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: c.fg,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: c.surfaceBorder),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.lightbulb_rounded,
                size: 18,
                color: Color(0xFFF59E0B),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Step-by-step guides are in Settings → Help & Support.',
                  style: TextStyle(color: c.muted, fontSize: 12.5, height: 1.4),
                ),
              ),
            ],
          ),
        ),
      ],
      actions: [
        AuthPrimaryButton(
          label: 'Start using LifeFlow',
          trailingIcon: Icons.arrow_forward_rounded,
          onPressed: onStart,
        ),
        const SizedBox(height: 4),
        AuthTextButton(label: 'Show me the guides', onPressed: onGuides),
      ],
    );
  }
}
