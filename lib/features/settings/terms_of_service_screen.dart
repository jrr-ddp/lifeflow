import 'package:flutter/material.dart';

class TermsOfServiceScreen extends StatelessWidget {
  const TermsOfServiceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Terms of Service')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'LifeFlow Terms of Service',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Last Updated: ${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}',
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
            const SizedBox(height: 24),

            _buildSection(
              '1. Acceptance of Terms',
              'By downloading, installing, or using LifeFlow ("the App"), you agree to be bound by these Terms of Service ("Terms"). If you do not agree to these Terms, do not use the App.',
            ),

            _buildSection(
              '2. Description of Service',
              '''LifeFlow is a personal finance management application that allows you to:

• Track income and expenses
• Manage bills and payment reminders
• Organize tasks and to-dos
• Track service and asset maintenance
• Generate financial reports
• Set up recurring transactions

The App is provided "as is" for your personal use.''',
            ),

            _buildSection('3. User Responsibilities', '''You agree to:

• Provide accurate information
• Keep your data backup (export regularly)
• Maintain the security of your device and app lock PIN
• Use the App in compliance with applicable laws
• Not use the App for illegal activities
• Not attempt to reverse engineer or modify the App'''),

            _buildSection(
              '4. Data and Privacy',
              '''• Your data is stored locally on your device
• You are responsible for backing up your data
• We do not access your financial data
• See our Privacy Policy for detailed information
• You own all data you input into the App''',
            ),

            _buildSection(
              '5. Intellectual Property',
              '''• The App and its content are owned by LifeFlow
• You are granted a limited, non-exclusive license to use the App
• You may not copy, modify, distribute, or sell the App
• LifeFlow logo and branding are our trademarks''',
            ),

            _buildSection(
              '6. Disclaimer of Warranties',
              '''THE APP IS PROVIDED "AS IS" WITHOUT WARRANTIES OF ANY KIND:

• We do not guarantee uninterrupted or error-free service
• We are not liable for data loss
• Financial decisions based on the App are your responsibility
• The App is not a substitute for professional financial advice
• Calculations and reports are for informational purposes only''',
            ),

            _buildSection(
              '7. Limitation of Liability',
              '''TO THE MAXIMUM EXTENT PERMITTED BY LAW:

• We are not liable for any indirect, incidental, or consequential damages
• Our total liability shall not exceed the amount you paid for the App (if any)
• We are not responsible for decisions made based on App data
• You use the App at your own risk''',
            ),

            _buildSection(
              '8. Account and Subscription',
              '''• Free Version: Available with local storage
• Pro Version (Future): May include cloud sync, advanced features
• Subscription terms will be clearly disclosed
• You can cancel subscriptions at any time''',
            ),

            _buildSection(
              '9. Updates and Modifications',
              '''• We may update the App to fix bugs or add features
• We may modify these Terms at any time
• Continued use after changes constitutes acceptance
• Major changes will be notified within the App''',
            ),

            _buildSection(
              '10. Termination',
              '''• You may stop using the App at any time
• Uninstalling the App removes all local data
• We reserve the right to discontinue the App
• These Terms survive termination where applicable''',
            ),

            _buildSection(
              '11. Third-Party Services',
              '''• The App may integrate with third-party services (future features)
• You are responsible for compliance with third-party terms
• We are not responsible for third-party service issues''',
            ),

            _buildSection(
              '12. Geographic Restrictions',
              '''• The App is available worldwide
• You are responsible for compliance with local laws
• Some features may not be available in all regions''',
            ),

            _buildSection(
              '13. Contact Information',
              '''For questions about these Terms:

Email: support@lifeflow.app
Website: www.lifeflow.app''',
            ),

            _buildSection(
              '14. Governing Law',
              'These Terms shall be governed by and construed in accordance with the laws of the United Arab Emirates, without regard to conflict of law principles.',
            ),

            const SizedBox(height: 32),

            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.amber.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.amber),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.info_outline, color: Colors.amber),
                      SizedBox(width: 8),
                      Text(
                        'Important Notice',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'LifeFlow is a personal finance tracking tool. It is not a substitute for professional financial advice. Always consult with a qualified financial advisor for important financial decisions.',
                    style: TextStyle(fontSize: 14, color: Colors.grey[800]),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(String title, String content) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(content, style: const TextStyle(fontSize: 14, height: 1.6)),
        ],
      ),
    );
  }
}
