import 'package:flutter/material.dart';
import 'privacy_policy_screen.dart';
import 'terms_of_service_screen.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('About LifeFlow')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // App Logo/Icon
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Icon(
                Icons.account_balance_wallet,
                size: 64,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(height: 24),

            // App Name
            const Text(
              'LifeFlow',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),

            // Version
            Text(
              'Version 1.0.0',
              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
            ),
            const SizedBox(height: 4),

            // Tagline
            Text(
              'One app for money, tasks & life',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
                fontStyle: FontStyle.italic,
              ),
            ),
            const SizedBox(height: 32),

            // Description
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'About',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'LifeFlow is your all-in-one personal finance and productivity companion. Track expenses, manage bills, organize tasks, and monitor asset maintenance—all in one beautiful, privacy-focused app.',
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.6,
                        color: Colors.grey[800],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Features
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Key Features',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildFeatureItem(Icons.attach_money, 'Money Management'),
                    _buildFeatureItem(Icons.receipt, 'Bills & Payments'),
                    _buildFeatureItem(Icons.task_alt, 'Task Management'),
                    _buildFeatureItem(Icons.build, 'Service Tracking'),
                    _buildFeatureItem(Icons.repeat, 'Recurring Transactions'),
                    _buildFeatureItem(Icons.bar_chart, 'Financial Reports'),
                    _buildFeatureItem(Icons.dark_mode, 'Dark Mode'),
                    _buildFeatureItem(Icons.lock, 'Privacy & Security'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Legal Links
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.policy),
                    title: const Text('Privacy Policy'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const PrivacyPolicyScreen(),
                        ),
                      );
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.description),
                    title: const Text('Terms of Service'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const TermsOfServiceScreen(),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Contact & Support
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Contact & Support',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildContactItem(Icons.email, 'jrr_ddp@yahoo.com'),
                    _buildContactItem(
                      Icons.language,
                      'https://watermelontech.netlify.app/',
                    ),
                    _buildContactItem(Icons.bug_report, 'Report a Bug'),
                    _buildContactItem(Icons.star, 'Rate Us'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Credits
            // Card(
            //   child: Padding(
            //     padding: const EdgeInsets.all(16),
            //     child: Column(
            //       crossAxisAlignment: CrossAxisAlignment.start,
            //       children: [
            //         const Text(
            //           'Credits',
            //           style: TextStyle(
            //             fontSize: 18,
            //             fontWeight: FontWeight.bold,
            //           ),
            //         ),
            //         const SizedBox(height: 12),
            //         Text(
            //           'Built with Flutter & Dart',
            //           style: TextStyle(fontSize: 14, color: Colors.grey[700]),
            //         ),
            //         const SizedBox(height: 8),
            //         Text(
            //           'Icons by Material Design',
            //           style: TextStyle(fontSize: 14, color: Colors.grey[700]),
            //         ),
            //         const SizedBox(height: 8),
            //         Text(
            //           'Database: Isar',
            //           style: TextStyle(fontSize: 14, color: Colors.grey[700]),
            //         ),
            //         const SizedBox(height: 8),
            //         Text(
            //           'Charts: fl_chart',
            //           style: TextStyle(fontSize: 14, color: Colors.grey[700]),
            //         ),
            //       ],
            //     ),
            //   ),
            // ),
            // const SizedBox(height: 24),

            // Copyright
            Text(
              '© ${DateTime.now().year} WaterMelon & LifeFlow. All rights reserved.',
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Made with ❤️ for better financial management',
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildFeatureItem(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.blue),
          const SizedBox(width: 12),
          Text(text, style: const TextStyle(fontSize: 14)),
        ],
      ),
    );
  }

  Widget _buildContactItem(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.grey[600]),
          const SizedBox(width: 12),
          Text(text, style: const TextStyle(fontSize: 14)),
        ],
      ),
    );
  }
}
