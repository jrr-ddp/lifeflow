import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../app/theme/lifeflow_theme.dart';
import '../../core/config/premium_config.dart';
import '../../core/platform/platform_info.dart';
import '../../core/widgets/life_dialog.dart';
import '../../providers/premium_status_provider.dart';
import '../../services/promo_code_service.dart';
import '../../services/purchase_service.dart';
import '../settings/privacy_policy_screen.dart';
import '../settings/terms_of_service_screen.dart';

class UpgradeScreen extends ConsumerStatefulWidget {
  const UpgradeScreen({super.key});

  @override
  ConsumerState<UpgradeScreen> createState() => _UpgradeScreenState();
}

class _UpgradeScreenState extends ConsumerState<UpgradeScreen>
    with WidgetsBindingObserver {
  List<StoreProduct> _products = [];
  String? _selectedProductId;
  bool _loadingProducts = true;
  bool _purchasing = false;
  bool _restoring = false;
  String? _errorMessage;
  bool _checkingAccess = true;
  bool _accessCheckFailed = false;
  bool _managing = false;
  bool _purchaseBlocked = false;
  CustomerInfo? _accessInfo;

  /// Google Play promo codes for an app's own products can't be redeemed on
  /// the web, and Play doesn't let another app open its Redeem screen (the
  /// link bounces to the browser: "That code didn't work … redeem it in that
  /// app"). They work in Google Play's purchase window: payment method →
  /// Redeem code. So guide the user there.
  Future<void> _openPlayRedeem() async {
    final lifetime = _products
        .where((p) => p.identifier == PremiumConfig.lifetimeProductId)
        .firstOrNull;
    final go = await showLifeConfirm(
      context,
      icon: Icons.redeem_rounded,
      title: 'Redeem a Google Play code',
      message:
          'Google Play codes are entered in Google Play\'s own '
          'payment window. You won\'t be charged.',
      bullets: const [
        'Tap Continue below (the code is for Lifetime).',
        'In the Google Play window, tap the payment method (under the price).',
        'Choose Redeem code, enter your code, then confirm.',
      ],
      note:
          'Or in the Play Store app: your profile → Payments & '
          'subscriptions → Redeem code. Then come back and tap Refresh '
          'purchase status.',
      confirmLabel: lifetime == null ? 'Got it' : 'Continue',
      confirmIcon: lifetime == null ? null : Icons.arrow_forward_rounded,
      cancelLabel: 'Not now',
    );
    if (!go || lifetime == null || !mounted) return;
    setState(() => _selectedProductId = lifetime.identifier);
    await _purchase();
  }

  /// Refresh purchase status: also picks up a code redeemed in the Play
  /// Store app (sync), and says plainly what it found.
  Future<void> _syncFromStore() async {
    if (!mounted) return;
    final before = _accessInfo;
    final hadStorePremium =
        before != null && PurchaseService.instance.hasPremium(before);
    setState(() {
      _checkingAccess = true;
      _accessCheckFailed = false;
    });
    try {
      final info = await PurchaseService.instance.syncStorePurchases();
      if (!mounted) return;
      await ref
          .read(premiumStatusProvider.notifier)
          .refresh(customerInfo: info);
      if (!mounted) return;
      final service = PurchaseService.instance;
      setState(() {
        _accessInfo = info;
        _purchaseBlocked =
            !service.hasPremium(info) && info.activeSubscriptions.isNotEmpty;
      });
      final hasPremium = service.hasPremium(info);
      if (hasPremium && !hadStorePremium) {
        _showSuccessSnackbar(context, message: 'Premium is now active!');
        Navigator.pop(context);
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 6),
          persist: false,
          content: Text(
            PlatformInfo.isIOS
                ? (hasPremium
                      ? 'Premium is already active on this Apple ID.'
                      : 'No App Store purchase found for this Apple ID yet.')
                : (hasPremium
                      ? 'Premium is already active on this Google account.'
                      : 'No Google Play purchase or code found for this Google '
                            'account yet.'),
          ),
        ),
      );
    } catch (error) {
      debugPrint('Purchase sync failed: $error');
      if (mounted) {
        setState(() {
          _accessCheckFailed = true;
          _errorMessage = PurchaseService.messageForError(error);
        });
      }
    } finally {
      if (mounted) setState(() => _checkingAccess = false);
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadProducts();
    _checkAccess();
  }

  Future<void> _loadProducts() async {
    if (!mounted) {
      return;
    }
    final previousSelection = _selectedProductId;
    setState(() {
      _loadingProducts = true;
      _errorMessage = null;
    });
    try {
      final products = await PurchaseService.instance.getProducts();
      final order = [
        PremiumConfig.lifetimeProductId,
        PremiumConfig.yearlyProductId,
        PremiumConfig.monthlyProductId,
      ];
      products.sort(
        (a, b) =>
            order.indexOf(a.identifier).compareTo(order.indexOf(b.identifier)),
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _products = products;
        _selectedProductId = products.isEmpty
            ? null
            : products
                  .firstWhere(
                    (p) => p.identifier == previousSelection,
                    orElse: () => products.firstWhere(
                      (p) => p.identifier == PremiumConfig.yearlyProductId,
                      orElse: () => products.first,
                    ),
                  )
                  .identifier;
      });
    } catch (error) {
      if (mounted) {
        setState(() {
          _products = [];
          _selectedProductId = null;
          _errorMessage = PurchaseService.messageForError(error);
        });
      }
    } finally {
      if (mounted) {
        setState(() => _loadingProducts = false);
      }
    }
  }

  /// Only reload status/catalog. Retrying never starts a purchase itself.
  Future<void> _retryBilling() async {
    if (_purchasing ||
        _restoring ||
        _managing ||
        _loadingProducts ||
        _checkingAccess) {
      return;
    }
    await Future.wait([_loadProducts(), _checkAccess()]);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        !_checkingAccess &&
        !_purchasing &&
        !_restoring &&
        !_loadingProducts) {
      _checkAccess();
    }
  }

  Future<void> _checkAccess() async {
    if (!mounted) {
      return;
    }
    setState(() {
      _checkingAccess = true;
      _accessCheckFailed = false;
    });
    try {
      final service = PurchaseService.instance;
      final info = await service.getCustomerInfo(forceRefresh: true);
      if (!mounted) {
        return;
      }
      await ref
          .read(premiumStatusProvider.notifier)
          .refresh(customerInfo: info);
      if (!mounted) {
        return;
      }
      setState(() {
        _accessInfo = info;
        _purchaseBlocked =
            !service.hasPremium(info) && info.activeSubscriptions.isNotEmpty;
        if (_products.isNotEmpty && !_loadingProducts) {
          _errorMessage = null;
        }
      });
    } catch (error) {
      debugPrint('Purchase eligibility check failed: $error');
      if (mounted) {
        setState(() {
          _accessCheckFailed = true;
          _errorMessage = PurchaseService.messageForError(error);
        });
      }
    } finally {
      if (mounted) {
        setState(() => _checkingAccess = false);
      }
    }
  }

  Future<void> _manageSubscriptions() async {
    if (_managing || _purchasing || _restoring) {
      return;
    }
    setState(() => _managing = true);
    try {
      // Open the full list so users with existing overlapping subscriptions
      // can review and cancel each one. Launching never cancels anything.
      final uri = Uri.parse(PlatformInfo.manageSubscriptionsUrl);
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && mounted) {
        setState(() => _errorMessage = PlatformInfo.manageSubscriptionsSteps);
      }
    } catch (error) {
      debugPrint('Could not open subscription management: $error');
      if (mounted) {
        setState(() => _errorMessage = PlatformInfo.manageSubscriptionsSteps);
      }
    } finally {
      if (mounted) {
        setState(() => _managing = false);
      }
    }
  }

  Future<void> _purchase() async {
    if (_selectedProductId == null ||
        _purchasing ||
        _restoring ||
        _checkingAccess ||
        _accessCheckFailed ||
        _managing ||
        _loadingProducts) {
      return;
    }
    final product = _products.firstWhere(
      (p) => p.identifier == _selectedProductId,
    );
    setState(() {
      _purchasing = true;
      _errorMessage = null;
    });
    try {
      final result = await PurchaseService.instance.purchase(product);
      if (!mounted) {
        return;
      }
      if (result == null) {
        // User cancelled checkout. Keep the paywall ready for another choice.
        return;
      }
      if (PurchaseService.instance.hasPremium(result)) {
        await ref
            .read(premiumStatusProvider.notifier)
            .refresh(customerInfo: result);
        if (mounted) {
          _showSuccessSnackbar(context);
          Navigator.pop(context);
        }
      } else {
        setState(
          () => _errorMessage =
              'Your purchase was returned, but Premium is not active yet. '
              'Refresh purchase status or use Restore previous purchase.',
        );
      }
    } on ActivePremiumPurchaseException catch (error) {
      if (!mounted) {
        return;
      }
      await ref
          .read(premiumStatusProvider.notifier)
          .refresh(customerInfo: error.customerInfo);
      if (mounted) {
        setState(() {
          _accessInfo = error.customerInfo;
          _purchaseBlocked =
              !PurchaseService.instance.hasPremium(error.customerInfo) &&
              error.customerInfo.activeSubscriptions.isNotEmpty;
          // With Premium active, the "… Premium is active" title already
          // says it; a red error on top only confuses.
          _errorMessage =
              PurchaseService.instance.hasPremium(error.customerInfo)
              ? null
              : 'You already have an active purchase. '
                    'Manage your existing subscription instead.';
        });
      }
    } catch (error) {
      debugPrint('Purchase failed: $error');
      if (mounted) {
        setState(() => _errorMessage = PurchaseService.messageForError(error));
      }
    } finally {
      if (mounted) {
        setState(() => _purchasing = false);
      }
    }
  }

  Future<void> _restore() async {
    if (_restoring ||
        _purchasing ||
        _managing ||
        _loadingProducts ||
        _checkingAccess) {
      return;
    }
    setState(() {
      _restoring = true;
      _errorMessage = null;
    });
    try {
      final info = await PurchaseService.instance.restorePurchases();
      if (!mounted) {
        return;
      }
      setState(() {
        _accessInfo = info;
        _purchaseBlocked =
            !PurchaseService.instance.hasPremium(info) &&
            info.activeSubscriptions.isNotEmpty;
      });
      await ref
          .read(premiumStatusProvider.notifier)
          .refresh(customerInfo: info);
      if (!mounted) {
        return;
      }
      if (PurchaseService.instance.hasPremium(info)) {
        _showSuccessSnackbar(context, message: 'Premium access restored!');
        Navigator.pop(context);
      } else {
        setState(
          () => _errorMessage =
              'No active purchases available to restore. '
              'Check that you are using the store account that made the purchase.',
        );
      }
    } catch (error, stackTrace) {
      debugPrint('Restore failed: $error\n$stackTrace');
      if (mounted) {
        setState(() => _errorMessage = PurchaseService.messageForError(error));
      }
    } finally {
      if (mounted) {
        setState(() => _restoring = false);
      }
    }
  }

  void _showSuccessSnackbar(
    BuildContext context, {
    String message = 'Welcome to Premium! 🎉',
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Theme.of(context).colorScheme.primary,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final premiumAsync = ref.watch(premiumStatusProvider);
    final hasPaidAccess =
        premiumAsync.valueOrNull?.isPremium == true || _purchaseBlocked;
    final lifetimeActive =
        _accessInfo
            ?.entitlements
            .active[PremiumConfig.premiumEntitlementId]
            ?.productIdentifier ==
        PremiumConfig.lifetimeProductId;
    // Bought or redeemed through Google Play (not a local trial / in-app code).
    final info = _accessInfo;
    final storePremium =
        info != null && PurchaseService.instance.hasPremium(info);
    // Lifetime owners only need "Manage subscriptions" if an old monthly /
    // yearly plan is still renewing.
    final showManage =
        hasPaidAccess &&
        (!lifetimeActive || (info?.activeSubscriptions.isNotEmpty ?? false));
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = isDark
        ? LifeFlowPalette.darkPrimary
        : LifeFlowPalette.lightPrimary;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // ── Hero Header ───────────────────────────────────────────────────
          SliverAppBar(
            expandedHeight: 220,
            pinned: true,
            backgroundColor: primaryColor,
            foregroundColor: Colors.white,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [primaryColor, primaryColor.withValues(alpha: 0.7)],
                  ),
                ),
                child: SafeArea(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(height: 40),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.star,
                          size: 40,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'LifeFlow Premium',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Unlock unlimited access',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Trial / status banner ────────────────────────────────
                  premiumAsync.when(
                    loading: () => const SizedBox.shrink(),
                    error: (_, _) => const SizedBox.shrink(),
                    data: (status) {
                      if (status.isPremium) {
                        return _StatusBanner(
                          icon: Icons.check_circle,
                          color: Colors.green,
                          message: 'You already have Premium access!',
                        );
                      }
                      if (status.isInTrial) {
                        return _StatusBanner(
                          icon: Icons.timer,
                          color: primaryColor,
                          message:
                              '${status.trialDaysLeft} day${status.trialDaysLeft == 1 ? '' : 's'} left in your free trial',
                        );
                      }
                      return _StatusBanner(
                        icon: Icons.lock,
                        color: Theme.of(context).colorScheme.error,
                        message: 'Your free trial has ended',
                      );
                    },
                  ),

                  const SizedBox(height: 24),

                  // ── What you get ─────────────────────────────────────────
                  Text(
                    'What you get',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...PremiumConfig.premiumFeatures.map(
                    (f) => _FeatureRow(feature: f),
                  ),

                  const SizedBox(height: 28),

                  if (hasPaidAccess) ...[
                    Text(
                      lifetimeActive
                          ? 'Lifetime Premium is active'
                          : 'Premium is active',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      lifetimeActive
                          ? 'No additional purchase is needed. If you previously '
                                'subscribed monthly or yearly, review those subscriptions '
                                'in ${PlatformInfo.storeName} to prevent further renewals.'
                          : 'No additional purchase is needed. Manage your '
                                'subscription in ${PlatformInfo.storeName}. To buy another plan, '
                                'cancel the current subscription and wait until it expires.',
                    ),
                  ] else ...[
                    // ── Pricing Plans ────────────────────────────────────────
                    Text(
                      'Choose a plan',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),

                    if (_loadingProducts)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: CircularProgressIndicator(),
                        ),
                      )
                    else if (_products.isEmpty)
                      Center(
                        child: Column(
                          children: [
                            const Text('Unable to load pricing.'),
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed:
                                  (_purchasing ||
                                      _restoring ||
                                      _checkingAccess ||
                                      _managing)
                                  ? null
                                  : _retryBilling,
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      )
                    else
                      ..._products.map(
                        (product) => _PlanCard(
                          product: product,
                          isSelected: _selectedProductId == product.identifier,
                          isRecommended:
                              product.identifier ==
                              PremiumConfig.yearlyProductId,
                          onTap: () {
                            if (_purchasing ||
                                _restoring ||
                                _checkingAccess ||
                                _loadingProducts ||
                                _managing) {
                              return;
                            }
                            setState(
                              () => _selectedProductId = product.identifier,
                            );
                          },
                        ),
                      ),
                  ],
                  const SizedBox(height: 16),

                  // ── Error message ────────────────────────────────────────
                  if (_errorMessage != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        _errorMessage!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                          fontSize: 13,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),

                  if (_errorMessage != null && !hasPaidAccess)
                    TextButton(
                      onPressed:
                          (_purchasing ||
                              _restoring ||
                              _checkingAccess ||
                              _loadingProducts ||
                              _managing)
                          ? null
                          : _retryBilling,
                      child: const Text('Refresh plans and status'),
                    ),
                  if (hasPaidAccess && !showManage)
                    const SizedBox.shrink()
                  else if (hasPaidAccess)
                    FilledButton.icon(
                      onPressed: (_managing || _purchasing || _restoring)
                          ? null
                          : _manageSubscriptions,
                      icon: const Icon(Icons.open_in_new),
                      label: Text(
                        _managing ? 'Opening...' : 'Manage subscriptions',
                      ),
                    )
                  else ...[
                    // ── Purchase button ──────────────────────────────────────
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton(
                        onPressed:
                            (_loadingProducts ||
                                _purchasing ||
                                _restoring ||
                                _checkingAccess ||
                                _accessCheckFailed ||
                                _managing ||
                                _products.isEmpty)
                            ? null
                            : _purchase,
                        child: _purchasing
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                'Continue',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                      ),
                    ),

                    if (_checkingAccess)
                      const Text('Checking purchase status...'),
                    if (_accessCheckFailed) ...[
                      const Text(
                        'Unable to verify purchase status. Check your connection.',
                      ),
                      TextButton(
                        onPressed:
                            (_purchasing ||
                                _restoring ||
                                _loadingProducts ||
                                _managing)
                            ? null
                            : _retryBilling,
                        child: const Text('Retry status check'),
                      ),
                    ],
                  ],
                  TextButton(
                    onPressed:
                        (_checkingAccess ||
                            _loadingProducts ||
                            _purchasing ||
                            _restoring ||
                            _managing)
                        ? null
                        : _syncFromStore,
                    child: const Text('Refresh purchase status'),
                  ),
                  const SizedBox(height: 12),

                  // ── Restore button ───────────────────────────────────────
                  SizedBox(
                    width: double.infinity,
                    child: TextButton(
                      onPressed:
                          (_restoring ||
                              _purchasing ||
                              _managing ||
                              _loadingProducts ||
                              _checkingAccess)
                          ? null
                          : _restore,
                      child: _restoring
                          ? const Text('Restoring...')
                          : const Text('Restore previous purchase'),
                    ),
                  ),

                  // ── Promo code (not needed once Google Play gave Premium) ─
                  // Not on iPhone: Apple doesn't allow unlocking paid
                  // features with the app's own codes (App Review 3.1.1).
                  // App Store Offer Codes are redeemed in Apple's own sheet.
                  if (!storePremium && !PlatformInfo.isIOS)
                    _PromoCodeSection(
                      onRedeemPlay: _openPlayRedeem,
                      onActivated: () async {
                        await ref
                            .read(premiumStatusProvider.notifier)
                            .refresh();
                        if (mounted) Navigator.pop(context);
                      },
                    ),

                  const SizedBox(height: 20),

                  // ── Legal ────────────────────────────────────────────────
                  Text(
                    PlatformInfo.isIOS
                        ? 'Payment will be charged to your Apple ID account at '
                              'confirmation of purchase. Subscriptions renew '
                              'automatically unless cancelled at least 24 hours '
                              'before the end of the current period. Your account '
                              'will be charged for renewal within 24 hours before '
                              'the end of the current period. Manage or cancel '
                              'subscriptions in your App Store account settings.'
                        : 'Payment will be charged to your account at confirmation. '
                              'Subscriptions renew automatically unless cancelled at least '
                              '24 hours before the end of the current period. '
                              'Manage or cancel subscriptions in your account settings.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(
                        context,
                      ).textTheme.bodySmall?.color?.withValues(alpha: 0.6),
                    ),
                    textAlign: TextAlign.center,
                  ),
                  // Apple requires working Terms of Use and Privacy Policy
                  // links in the purchase screen for subscriptions (3.1.2).
                  if (PlatformInfo.isIOS) const _LegalLinks(),

                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Sub-widgets ─────────────────────────────────────────────────────────────

/// "Terms of Use · Privacy Policy" under the purchase legal text.
class _LegalLinks extends StatelessWidget {
  const _LegalLinks();

  void _open(BuildContext context, Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall?.copyWith(
      color: Theme.of(context).colorScheme.primary,
      fontWeight: FontWeight.w600,
    );
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          TextButton(
            onPressed: () => _open(context, const TermsOfServiceScreen()),
            child: Text('Terms of Use', style: style),
          ),
          Text('·', style: Theme.of(context).textTheme.bodySmall),
          TextButton(
            onPressed: () => _open(context, const PrivacyPolicyScreen()),
            child: Text('Privacy Policy', style: style),
          ),
        ],
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String message;
  const _StatusBanner({
    required this.icon,
    required this.color,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  final PremiumFeature feature;
  const _FeatureRow({required this.feature});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(feature.icon, style: const TextStyle(fontSize: 22)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  feature.title,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
                Text(
                  feature.description,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Promo Code Section ───────────────────────────────────────────────────────

class _PromoCodeSection extends StatefulWidget {
  final VoidCallback onActivated;
  final VoidCallback onRedeemPlay;
  const _PromoCodeSection({
    required this.onActivated,
    required this.onRedeemPlay,
  });

  @override
  State<_PromoCodeSection> createState() => _PromoCodeSectionState();
}

class _PromoCodeSectionState extends State<_PromoCodeSection> {
  bool _expanded = false;
  bool _applying = false;
  bool _loadingStatus = true;
  String? _activeCode;
  DateTime? _expiryDate;
  String? _error;
  final _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadActivePromo();
  }

  Future<void> _loadActivePromo() async {
    final code = await PromoCodeService.instance.activeCode;
    final expiry = await PromoCodeService.instance.expiryDate;
    if (!mounted) {
      return;
    }
    setState(() {
      _activeCode = code;
      _expiryDate = expiry;
      _loadingStatus = false;
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _apply() async {
    final code = _controller.text.replaceAll(RegExp(r'\s'), '').toUpperCase();
    if (code.isEmpty) {
      return;
    }
    // Prevent re-entry of an already-active code
    if (_activeCode != null && code == _activeCode) {
      setState(() => _error = 'This code is already active on your account.');
      return;
    }
    setState(() {
      _applying = true;
      _error = null;
    });
    final result = await PromoCodeService.instance.activate(code);
    if (!mounted) {
      return;
    }
    if (result == PromoActivationResult.success) {
      widget.onActivated();
    } else {
      setState(() {
        _error = _messageFor(result, code);
        _applying = false;
      });
    }
  }

  String _messageFor(PromoActivationResult result, String code) {
    final start = PremiumConfig.promoCodes[code]?.startDate;
    switch (result) {
      case PromoActivationResult.alreadyUsed:
        return 'This code was already used on this phone. '
            'Each code works once.';
      case PromoActivationResult.notStarted:
        return start == null
            ? 'This offer has not started yet.'
            : 'This offer starts on ${DateFormat('d MMM yyyy').format(start)}.';
      case PromoActivationResult.ended:
        return 'This offer has ended.';
      case PromoActivationResult.invalid:
      case PromoActivationResult.success:
        return 'Invalid promo code. Please check and try again.';
    }
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;

    if (_loadingStatus) {
      return const SizedBox.shrink();
    }

    // Already has an active promo — show its status, no input needed
    if (_activeCode != null) {
      final isLifetime = _expiryDate == null;
      final daysLeft = isLifetime
          ? null
          : _expiryDate!.difference(DateTime.now()).inDays + 1;
      final label = isLifetime
          ? 'Lifetime access'
          : '$daysLeft day${daysLeft == 1 ? '' : 's'} remaining';

      return Container(
        margin: const EdgeInsets.only(top: 4, bottom: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.green.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
          border: Border.all(color: Colors.green.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            const Icon(Icons.local_offer, color: Colors.green, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Promo code active: $_activeCode',
                    style: const TextStyle(
                      color: Colors.green,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                  Text(
                    label,
                    style: TextStyle(
                      color: Colors.green.shade700,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    // No active promo — show expandable input
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        TextButton(
          onPressed: () => setState(() => _expanded = !_expanded),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Have a promo code?',
                style: TextStyle(color: primary, fontSize: 13),
              ),
              const SizedBox(width: 4),
              Icon(
                _expanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                size: 18,
                color: primary,
              ),
            ],
          ),
        ),
        if (_expanded) ...[
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  textCapitalization: TextCapitalization.characters,
                  decoration: InputDecoration(
                    hintText: 'Enter promo code',
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
                    ),
                    errorText: _error,
                  ),
                  onSubmitted: (_) => _apply(),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton(
                onPressed: _applying ? null : _apply,
                child: _applying
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Apply'),
              ),
            ],
          ),
          const SizedBox(height: 4),
          TextButton.icon(
            onPressed: widget.onRedeemPlay,
            icon: Icon(Icons.redeem_rounded, size: 18, color: primary),
            label: Text(
              'Got a Google Play code? Here\'s how to use it',
              style: TextStyle(color: primary, fontSize: 13),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class _PlanCard extends StatelessWidget {
  final StoreProduct product;
  final bool isSelected;
  final bool isRecommended;
  final VoidCallback onTap;

  const _PlanCard({
    required this.product,
    required this.isSelected,
    required this.isRecommended,
    required this.onTap,
  });

  String get _planLabel {
    if (product.identifier == PremiumConfig.lifetimeProductId) {
      return 'Lifetime';
    }
    if (product.identifier == PremiumConfig.yearlyProductId) {
      return 'Yearly';
    }
    return 'Monthly';
  }

  String get _sublabel {
    if (product.identifier == PremiumConfig.lifetimeProductId) {
      return 'Pay once, own forever';
    }
    if (product.identifier == PremiumConfig.yearlyProductId) {
      return 'Best value — save ~45%';
    }
    return 'Billed monthly';
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final borderColor = isSelected ? primary : Theme.of(context).dividerColor;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isSelected
              ? primary.withValues(alpha: 0.08)
              : Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
          border: Border.all(color: borderColor, width: isSelected ? 2 : 1),
        ),
        child: Row(
          children: [
            // Radio indicator
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? primary : Theme.of(context).dividerColor,
                  width: 2,
                ),
                color: isSelected ? primary : Colors.transparent,
              ),
              child: isSelected
                  ? const Icon(Icons.check, size: 14, color: Colors.white)
                  : null,
            ),
            const SizedBox(width: 14),
            // Plan info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        _planLabel,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: isSelected ? primary : null,
                        ),
                      ),
                      if (isRecommended) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: primary,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Text(
                            'Best value',
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  Text(_sublabel, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
            // Price
            Text(
              product.priceString,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: isSelected ? primary : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
