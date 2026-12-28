import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/branding/app_brand.dart';
import '../../core/config/app_links_config.dart';
import '../../core/platform/platform_info.dart';
import '../../core/widgets/motion.dart';
import '../accounts/widgets/account_card.dart' show BankCardSurface;
import 'privacy_policy_screen.dart';
import 'support_links.dart';
import 'terms_of_service_screen.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static final Future<PackageInfo> _packageInfo = PackageInfo.fromPlatform();

  static const _features = [
    (
      Icons.account_balance_wallet_rounded,
      'Money',
      'Income, expenses & accounts',
      Color(0xFF10B981),
    ),
    (
      Icons.receipt_long_rounded,
      'Bills',
      'Reminders before due',
      Color(0xFFF59E0B),
    ),
    (
      Icons.task_alt_rounded,
      'Tasks',
      'To-dos with due dates',
      Color(0xFF8B5CF6),
    ),
    (
      Icons.build_rounded,
      'Services',
      'Car, AC, home upkeep',
      Color(0xFF0EA5E9),
    ),
    (
      Icons.pie_chart_rounded,
      'Reports',
      'Where your money goes',
      Color(0xFFEC4899),
    ),
    (
      Icons.repeat_rounded,
      'Recurring',
      'Salary, rent, subscriptions',
      Color(0xFF6366F1),
    ),
  ];

  void _push(BuildContext context, Widget screen) {
    HapticFeedback.lightImpact();
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  Future<void> _share(BuildContext context) async {
    HapticFeedback.lightImpact();
    try {
      await Share.share(
        AppLinksConfig.getShareMessage(),
        subject: AppBrand.fullName,
      );
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Unable to share')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = LifeFlowScreenTheme.services(context);
    final accent = LifeFlowPalette.brandEndOf(context);

    return Scaffold(
      backgroundColor: colors.body,
      appBar: AppBar(
        backgroundColor: colors.header,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text('About LifeFlow'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          EntranceMotion(
            style: EntranceStyle.flip,
            child: _AboutHero(packageInfo: _packageInfo),
          ),
          const SizedBox(height: 18),

          EntranceMotion(
            index: 1,
            child: _SectionLabel('What\'s inside', accent: accent),
          ),
          EntranceMotion(
            index: 2,
            child: LayoutBuilder(
              builder: (context, constraints) {
                const gap = 10.0;
                final width = (constraints.maxWidth - gap) / 2;
                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    for (final f in _features)
                      SizedBox(
                        width: width,
                        child: _FeatureTile(
                          icon: f.$1,
                          title: f.$2,
                          text: f.$3,
                          color: f.$4,
                          colors: colors,
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 18),

          EntranceMotion(
            index: 3,
            child: _SectionLabel('Built for privacy', accent: accent),
          ),
          EntranceMotion(
            index: 4,
            child: _ListCard(
              colors: colors,
              children: [
                _InfoRow(
                  icon: Icons.phone_android_rounded,
                  title: 'Stays on your phone',
                  text: 'Your records are never uploaded to our servers.',
                  accent: accent,
                ),
                _InfoRow(
                  icon: Icons.lock_outline_rounded,
                  title: 'PIN & fingerprint lock',
                  text: 'Only you can open your LifeFlow.',
                  accent: accent,
                ),
                _InfoRow(
                  icon: Icons.money_off_rounded,
                  title: 'No ads, no selling data',
                  text: 'We earn from Premium, not from you.',
                  accent: accent,
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          EntranceMotion(
            index: 5,
            child: _SectionLabel('Support', accent: accent),
          ),
          EntranceMotion(
            index: 6,
            child: _ListCard(
              colors: colors,
              children: [
                _ActionRow(
                  icon: Icons.mail_outline_rounded,
                  title: 'Send feedback',
                  subtitle: kSupportEmail,
                  accent: accent,
                  onTap: () => openSupportEmail(context),
                ),
                _ActionRow(
                  icon: Icons.bug_report_outlined,
                  title: 'Report a bug',
                  subtitle: 'Tell us what went wrong',
                  accent: accent,
                  onTap: () =>
                      openSupportEmail(context, subject: 'LifeFlow bug report'),
                ),
                // On iPhone these wait for the App Store ID (see
                // AppLinksConfig.canLinkToStore).
                if (AppLinksConfig.canLinkToStore) ...[
                  _ActionRow(
                    icon: Icons.star_outline_rounded,
                    title: 'Rate LifeFlow',
                    subtitle: PlatformInfo.isIOS
                        ? 'On the App Store'
                        : 'On Google Play',
                    accent: accent,
                    onTap: () => openExternalLink(
                      context,
                      PlatformInfo.isIOS
                          ? AppLinksConfig.appStoreReviewUrl
                          : AppLinksConfig.playStoreUrl,
                    ),
                  ),
                  _ActionRow(
                    icon: Icons.share_outlined,
                    title: 'Share with a friend',
                    subtitle: 'Send a download link',
                    accent: accent,
                    onTap: () => _share(context),
                  ),
                ],
                _ActionRow(
                  icon: Icons.language_rounded,
                  title: 'Website',
                  subtitle: 'watermelon.team',
                  accent: accent,
                  onTap: () => openExternalLink(context, kCompanyWebsite),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          EntranceMotion(
            index: 7,
            child: _SectionLabel('Legal', accent: accent),
          ),
          EntranceMotion(
            index: 8,
            child: _ListCard(
              colors: colors,
              children: [
                _ActionRow(
                  icon: Icons.shield_outlined,
                  title: 'Privacy Policy',
                  subtitle: 'What stays on your phone',
                  accent: accent,
                  onTap: () => _push(context, const PrivacyPolicyScreen()),
                ),
                _ActionRow(
                  icon: Icons.gavel_rounded,
                  title: 'Terms of Service',
                  subtitle: 'The rules for using LifeFlow',
                  accent: accent,
                  onTap: () => _push(context, const TermsOfServiceScreen()),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          Text(
            '© ${DateTime.now().year} WaterMelon. All rights reserved.',
            style: Theme.of(context).textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            'Made with ❤️ by WaterMelon',
            style: Theme.of(context).textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Center(
            child: TextButton(
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                textStyle: const TextStyle(
                  fontSize: 12,
                  decoration: TextDecoration.underline,
                ),
              ),
              onPressed: () async {
                HapticFeedback.lightImpact();
                final info = await _packageInfo;
                if (!context.mounted) return;
                showLicensePage(
                  context: context,
                  applicationName: AppBrand.name,
                  applicationVersion: info.version,
                  applicationLegalese: '© ${DateTime.now().year} WaterMelon',
                );
              },
              child: const Text('Open-source licences'),
            ),
          ),
        ],
      ),
    );
  }
}

class _AboutHero extends StatelessWidget {
  final Future<PackageInfo> packageInfo;

  const _AboutHero({required this.packageInfo});

  @override
  Widget build(BuildContext context) {
    const white70 = Color(0xB3FFFFFF);
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: BankCardSurface(
        colors: [
          LifeFlowPalette.brandStartOf(context),
          LifeFlowPalette.brandEndOf(context),
        ],
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
        child: Column(
          children: [
            // The app icon exactly as on the home screen: the drop fills
            // the tile, no extra white frame around it.
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(26),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.22),
                    blurRadius: 22,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(26),
                child: Image.asset(
                  AppBrand.appIconAsset,
                  width: 104,
                  height: 104,
                  fit: BoxFit.cover,
                  excludeFromSemantics: true,
                ),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              AppBrand.name,
              style: TextStyle(
                color: Colors.white,
                fontSize: 26,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
            const Text(
              AppBrand.byline,
              style: TextStyle(color: white70, fontSize: 13),
            ),
            const SizedBox(height: 10),
            const Text(
              'One calm place for your money, bills, tasks and services.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, fontSize: 14, height: 1.4),
            ),
            const SizedBox(height: 14),
            FutureBuilder<PackageInfo>(
              future: packageInfo,
              builder: (context, snapshot) {
                final info = snapshot.data;
                final label = info == null
                    ? (snapshot.hasError ? 'Version unavailable' : 'Version …')
                    : 'Version ${info.version} (${info.buildNumber})';
                return Material(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(20),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    // Copy the version for support emails.
                    onTap: info == null
                        ? null
                        : () async {
                            HapticFeedback.selectionClick();
                            await Clipboard.setData(
                              ClipboardData(text: '${AppBrand.name} $label'),
                            );
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Version copied')),
                            );
                          },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.verified_rounded,
                            size: 14,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            label,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  final Color accent;

  const _SectionLabel(this.text, {required this.accent});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 10),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          color: accent,
          fontSize: 12,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.1,
        ),
      ),
    );
  }
}

class _FeatureTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String text;
  final Color color;
  final LifeFlowScreenColors colors;

  const _FeatureTile({
    required this.icon,
    required this.title,
    required this.text,
    required this.color,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, size: 19, color: color),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _ListCard extends StatelessWidget {
  final LifeFlowScreenColors colors;
  final List<Widget> children;

  const _ListCard({required this.colors, required this.children});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
        border: Border.all(color: theme.dividerColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.10 : 0.03),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0)
              Divider(height: 1, indent: 64, color: theme.dividerColor),
            children[i],
          ],
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String text;
  final Color accent;

  const _InfoRow({
    required this.icon,
    required this.title,
    required this.text,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          _IconBox(icon: icon, accent: accent),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(text, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color accent;
  final VoidCallback onTap;

  const _ActionRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            _IconBox(icon: icon, accent: accent),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: theme.textTheme.bodySmall?.color,
            ),
          ],
        ),
      ),
    );
  }
}

class _IconBox extends StatelessWidget {
  final IconData icon;
  final Color accent;

  const _IconBox({required this.icon, required this.accent});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Icon(icon, size: 19, color: accent),
    );
  }
}
