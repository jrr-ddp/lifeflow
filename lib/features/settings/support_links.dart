import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

/// Support contact used by About, Privacy Policy and Terms.
const String kSupportEmail = 'support@watermelon.team';
const String kCompanyWebsite = 'https://watermelon.team/';

/// Opens the mail app with a pre-filled subject. Falls back to copying the
/// address when no mail app is available.
Future<void> openSupportEmail(
  BuildContext context, {
  String subject = 'LifeFlow feedback',
}) async {
  HapticFeedback.lightImpact();
  final uri = Uri(
    scheme: 'mailto',
    path: kSupportEmail,
    query: 'subject=${Uri.encodeComponent(subject)}',
  );
  var opened = false;
  try {
    opened = await launchUrl(uri);
  } catch (_) {}
  if (opened || !context.mounted) return;
  await Clipboard.setData(const ClipboardData(text: kSupportEmail));
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(content: Text('No mail app found — email address copied')),
  );
}

/// Opens [url] in the browser (or the store app for store links).
Future<void> openExternalLink(BuildContext context, String url) async {
  HapticFeedback.lightImpact();
  var opened = false;
  try {
    opened = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
  } catch (_) {}
  if (opened || !context.mounted) return;
  ScaffoldMessenger.of(
    context,
  ).showSnackBar(const SnackBar(content: Text('Could not open the link')));
}
