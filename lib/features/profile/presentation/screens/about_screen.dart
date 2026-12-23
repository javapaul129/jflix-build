import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/constants/app_links.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../home/presentation/widgets/pixel_brand.dart';

class AboutJFlix extends StatelessWidget {
  const AboutJFlix({super.key});

  Future<void> _openProfile(BuildContext context) async {
    try {
      if (await launchUrl(Uri.parse(AppLinks.facebook),
          mode: LaunchMode.externalApplication)) return;
    } catch (_) {}
    if (!context.mounted) return;
    await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
                title: const Text('Facebook'),
                content: const SelectableText(AppLinks.facebook),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Close'))
                ]));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text('About JFlix')),
      body: SafeArea(
          child: ListView(padding: const EdgeInsets.all(24), children: [
        const SizedBox(height: 30),
        const Center(child: PixelMark(height: 52)),
        const SizedBox(height: 14),
        const Center(
            child: Text('Version 2.0.1',
                style: TextStyle(color: AppColors.textMuted))),
        const SizedBox(height: 40),
        const Text('DESIGN & DEVELOPMENT',
            style: TextStyle(
                fontSize: 11,
                color: AppColors.textMuted,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.5)),
        const SizedBox(height: 12),
        ListTile(
            tileColor: AppColors.surface,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            leading:
                const Icon(Icons.facebook, size: 32, color: Color(0xff70aaff)),
            title: const Text(AppLinks.creator,
                style: TextStyle(fontWeight: FontWeight.bold)),
            subtitle: const Text('Facebook  ·  @johnpaul.camerino'),
            trailing: const Icon(Icons.open_in_new_rounded, size: 18),
            onTap: () => _openProfile(context)),
        const SizedBox(height: 28),
        const Text(
            'JFlix is free and open-source software under GNU GPL v3. '
            'The JFlix core contains no analytics or advertising SDK. '
            'Third-party addons and providers are separate services/code and '
            'can see requests made to them. CloudStream extensions run '
            'inside JFlix and are not sandboxed. Use only links and '
            'providers you have permission to access.',
            style: TextStyle(color: AppColors.textMuted, height: 1.6)),
        const SizedBox(height: 16),
        ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Source code'),
            subtitle: const Text('github.com/javapaul129/jflix-build'),
            trailing: const Icon(Icons.open_in_new_rounded, size: 18),
            onTap: () => launchUrl(Uri.parse(AppLinks.sourceCode),
                mode: LaunchMode.externalApplication)),
        ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Privacy'),
            trailing: const Icon(Icons.open_in_new_rounded, size: 18),
            onTap: () => launchUrl(Uri.parse(AppLinks.privacy),
                mode: LaunchMode.externalApplication)),
        ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Security'),
            trailing: const Icon(Icons.open_in_new_rounded, size: 18),
            onTap: () => launchUrl(Uri.parse(AppLinks.security),
                mode: LaunchMode.externalApplication)),
        const SizedBox(height: 16),
        ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Open-source notices'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => showLicensePage(
                context: context,
                applicationName: 'JFlix',
                applicationVersion: '2.0.1')),
        ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('GNU GPL v3'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              final license = await rootBundle.loadString('assets/LICENSE.txt');
              if (!context.mounted) return;
              Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                      builder: (_) => Scaffold(
                          appBar: AppBar(title: const Text('License')),
                          body: SafeArea(
                              child: SingleChildScrollView(
                                  padding: const EdgeInsets.all(22),
                                  child: SelectableText(
                                      'JFlix is a modified version of OpenFlix v1.1.1 by Husnain-code-byte and contributors. '
                                      'Changes include the interface, branding, catalogs, playback controls and subtitle rendering. '
                                      'This program comes without warranty. You may redistribute it under the license below.\n\n$license'))))));
            }),
        const Text(
            'Metadata from Cinemeta, AniList and TMDB where configured. This product uses the TMDB API but is not endorsed or certified by TMDB.',
            style: TextStyle(
                color: AppColors.textMuted, fontSize: 12, height: 1.5)),
      ])));
}
