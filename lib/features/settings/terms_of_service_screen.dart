import 'package:flutter/material.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';

class TermsOfServiceScreen extends StatelessWidget {
  const TermsOfServiceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = LifeFlowScreenTheme.services(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final warning = Theme.of(context).brightness == Brightness.dark
        ? LifeFlowPalette.darkWarning
        : LifeFlowPalette.lightWarning;

    return Scaffold(
      backgroundColor: colors.body,
      appBar: AppBar(
        backgroundColor: colors.header,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text('Terms of Service'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _TermsHeaderCard(
              title: 'LifeFlow Terms of Service',
              subtitle:
                  'Last Updated: ${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}',
              colors: colors,
              isDark: isDark,
            ),
            const SizedBox(height: 16),

            _TermsSectionCard(
              title: '1. Acceptance of Terms',
              content:
                  'By downloading, installing, or using LifeFlow ("the App"), you agree to be bound by these Terms of Service ("Terms"). If you do not agree to these Terms, do not use the App.',
              colors: colors,
            ),
            _TermsSectionCard(
              title: '2. Description of Service',
              content:
                  'LifeFlow is a personal finance management application that allows you to:\n\n'
                  '• Track income and expenses\n'
                  '• Manage bills and payment reminders\n'
                  '• Organize tasks and to-dos\n'
                  '• Track service and asset maintenance\n'
                  '• Generate financial reports\n'
                  '• Set up recurring transactions\n\n'
                  'The App is provided "as is" for your personal use.',
              colors: colors,
            ),
            _TermsSectionCard(
              title: '3. User Responsibilities',
              content:
                  'You agree to:\n\n'
                  '• Provide accurate information\n'
                  '• Keep your data backup (export regularly)\n'
                  '• Maintain the security of your device and app lock PIN\n'
                  '• Use the App in compliance with applicable laws\n'
                  '• Not use the App for illegal activities\n'
                  '• Not attempt to reverse engineer or modify the App',
              colors: colors,
            ),
            _TermsSectionCard(
              title: '4. Data and Privacy',
              content:
                  '• Your data is stored locally on your device\n'
                  '• You are responsible for backing up your data\n'
                  '• We do not access your financial data\n'
                  '• See our Privacy Policy for detailed information\n'
                  '• You own all data you input into the App',
              colors: colors,
            ),
            _TermsSectionCard(
              title: '5. Intellectual Property',
              content:
                  '• The App and its content are owned by LifeFlow\n'
                  '• You are granted a limited, non-exclusive license to use the App\n'
                  '• You may not copy, modify, distribute, or sell the App\n'
                  '• LifeFlow logo and branding are our trademarks',
              colors: colors,
            ),
            _TermsSectionCard(
              title: '6. Disclaimer of Warranties',
              content:
                  'THE APP IS PROVIDED "AS IS" WITHOUT WARRANTIES OF ANY KIND:\n\n'
                  '• We do not guarantee uninterrupted or error-free service\n'
                  '• We are not liable for data loss\n'
                  '• Financial decisions based on the App are your responsibility\n'
                  '• The App is not a substitute for professional financial advice\n'
                  '• Calculations and reports are for informational purposes only',
              colors: colors,
            ),
            _TermsSectionCard(
              title: '7. Limitation of Liability',
              content:
                  'TO THE MAXIMUM EXTENT PERMITTED BY LAW:\n\n'
                  '• We are not liable for any indirect, incidental, or consequential damages\n'
                  '• Our total liability shall not exceed the amount you paid for the App (if any)\n'
                  '• We are not responsible for decisions made based on App data\n'
                  '• You use the App at your own risk',
              colors: colors,
            ),
            _TermsSectionCard(
              title: '8. Account and Subscription',
              content:
                  '• Free Version: Available with local storage\n'
                  '• Pro Version (Future): May include cloud sync and advanced features\n'
                  '• Subscription terms will be clearly disclosed\n'
                  '• You can cancel subscriptions at any time',
              colors: colors,
            ),
            _TermsSectionCard(
              title: '9. Updates and Modifications',
              content:
                  '• We may update the App to fix bugs or add features\n'
                  '• We may modify these Terms at any time\n'
                  '• Continued use after changes constitutes acceptance\n'
                  '• Major changes will be notified within the App',
              colors: colors,
            ),
            _TermsSectionCard(
              title: '10. Termination',
              content:
                  '• You may stop using the App at any time\n'
                  '• Uninstalling the App removes all local data\n'
                  '• We reserve the right to discontinue the App\n'
                  '• These Terms survive termination where applicable',
              colors: colors,
            ),
            _TermsSectionCard(
              title: '11. Third-Party Services',
              content:
                  '• The App may integrate with third-party services (future features)\n'
                  '• You are responsible for compliance with third-party terms\n'
                  '• We are not responsible for third-party service issues',
              colors: colors,
            ),
            _TermsSectionCard(
              title: '12. Geographic Restrictions',
              content:
                  '• The App is available worldwide\n'
                  '• You are responsible for compliance with local laws\n'
                  '• Some features may not be available in all regions',
              colors: colors,
            ),
            _TermsSectionCard(
              title: '13. Contact Information',
              content:
                  'For questions about these Terms:\n\n'
                  'Email: support@watermelon.team\n'
                  'Website: https://watermelon.team/',
              colors: colors,
            ),
            _TermsSectionCard(
              title: '14. Governing Law',
              content:
                  'These Terms shall be governed by and construed in accordance with the laws of the United Arab Emirates, without regard to conflict of law principles.',
              colors: colors,
            ),
            const SizedBox(height: 16),

            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: warning.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: warning.withValues(alpha: 0.24),
                  width: 1,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline, color: warning),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'LifeFlow is a personal finance tracking tool. It is not a substitute for professional financial advice. Always consult a qualified financial advisor for important decisions.',
                      style: Theme.of(
                        context,
                      ).textTheme.bodyMedium?.copyWith(height: 1.5),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _TermsHeaderCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final LifeFlowScreenColors colors;
  final bool isDark;

  const _TermsHeaderCard({
    required this.title,
    required this.subtitle,
    required this.colors,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
        border: Border.all(color: Theme.of(context).dividerColor, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.12 : 0.03),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _TermsSectionCard extends StatelessWidget {
  final String title;
  final String content;
  final LifeFlowScreenColors colors;

  const _TermsSectionCard({
    required this.title,
    required this.content,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
        border: Border.all(color: Theme.of(context).dividerColor, width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              content,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(height: 1.6),
            ),
          ],
        ),
      ),
    );
  }
}
