import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../providers/settings_provider.dart';
import '../services/notification_service.dart';
import '../theme/app_colors.dart';
import 'onboarding_screen.dart';
import 'settings_subpages.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = Provider.of<SettingsProvider>(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Header: Back Arrow (if can pop) + Settings Title
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
              child: Row(
                children: [
                  if (Navigator.canPop(context)) ...[
                    IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white, size: 24),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const SizedBox(width: 8),
                  ],
                  const Text(
                    'Settings',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),

            // Scrollable Settings Content
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  const SizedBox(height: 4),

                  // Section 1: In-App Configuration
                  _buildSectionHeader('PREFERENCES & PLAYBACK'),

                  // 1. Account Profile
                  _buildSettingTile(
                    icon: Icons.person_outline,
                    title: 'Account',
                    subtitle: '${settings.username} • ${settings.email}',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const AccountSettingsScreen()),
                      );
                    },
                  ),

                  // 2. Audio Streaming Quality
                  _buildSettingTile(
                    icon: Icons.high_quality_outlined,
                    title: 'Streaming configuration',
                    subtitle: 'Stream: ${settings.audioQuality} (Lossless HD)',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const StreamingConfigurationScreen()),
                      );
                    },
                  ),

                  // 3. About & Support (In-App)
                  _buildSettingTile(
                    icon: Icons.info_outline,
                    title: 'About and support',
                    subtitle: 'Version 1.0.0 • Exotic Realtime Music Engine',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const AboutSettingsScreen()),
                      );
                    },
                  ),

                  // Section 2: Creator & Artist Portal
                  _buildSectionHeader('CREATOR & ARTISTS'),
                  _buildLinkTile(
                    icon: Icons.cloud_upload_outlined,
                    title: 'Free Music Distribution',
                    subtitle: 'Release your songs on EXOTIC worldwide',
                    url: 'https://exoticmusic.xsupreme.world/free-distribution.html',
                  ),

                  // Section 3: Official Website & Support
                  _buildSectionHeader('WEBSITE & SUPPORT'),
                  _buildLinkTile(
                    icon: Icons.language,
                    title: 'Our Website',
                    subtitle: 'exoticmusic.xsupreme.world',
                    url: 'https://exoticmusic.xsupreme.world',
                  ),
                  _buildLinkTile(
                    icon: Icons.business_outlined,
                    title: 'About Us',
                    subtitle: 'Our story, mission & music engineering',
                    url: 'https://exoticmusic.xsupreme.world/about.html',
                  ),
                  _buildLinkTile(
                    icon: Icons.support_agent_outlined,
                    title: 'Contact Us',
                    subtitle: 'Get support: owner@xsupreme.world',
                    url: 'https://exoticmusic.xsupreme.world/contact.html',
                  ),

                  // Section 4: Legal & Policies
                  _buildSectionHeader('LEGAL & PRIVACY'),
                  _buildLinkTile(
                    icon: Icons.privacy_tip_outlined,
                    title: 'Privacy Policy',
                    subtitle: 'User privacy & data standards',
                    url: 'https://exoticmusic.xsupreme.world/privacy-policy.html',
                  ),
                  _buildLinkTile(
                    icon: Icons.description_outlined,
                    title: 'Terms of Use',
                    subtitle: 'Platform terms & listening conditions',
                    url: 'https://exoticmusic.xsupreme.world/terms.html',
                  ),
                  _buildLinkTile(
                    icon: Icons.delete_forever_outlined,
                    title: 'Data & Account Deletion',
                    subtitle: 'Request account & personal data purge',
                    url: 'https://exoticmusic.xsupreme.world/data-deletion.html',
                  ),

                  const SizedBox(height: 32),

                  // Log out Button
                  Center(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white24),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 12),
                      ),
                      onPressed: () => _showLogoutSheet(context, settings),
                      child: const Text('Log out', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    ),
                  ),

                  const SizedBox(height: 120),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 6, left: 4),
      child: Text(
        title,
        style: const TextStyle(
          color: AppColors.primary,
          fontSize: 11,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildSettingTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 2, horizontal: 4),
      leading: Icon(icon, color: Colors.white, size: 24),
      title: Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
      subtitle: Text(subtitle, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
      trailing: const Icon(Icons.chevron_right, color: Colors.white54, size: 20),
      onTap: onTap,
    );
  }

  Widget _buildLinkTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required String url,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 2, horizontal: 4),
      leading: Icon(icon, color: Colors.white70, size: 24),
      title: Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14)),
      subtitle: Text(subtitle, style: const TextStyle(color: AppColors.textSecondary, fontSize: 11)),
      trailing: const Icon(Icons.open_in_new, color: Colors.white38, size: 18),
      onTap: () => NotificationService.openUrl(url),
    );
  }

  void _showLogoutSheet(BuildContext context, SettingsProvider settings) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF181818),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const Icon(Icons.logout, color: Colors.redAccent, size: 36),
              const SizedBox(height: 12),
              const Text(
                'Log out of account?',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Are you sure you want to log out of ${settings.username} profile?',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white24),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.redAccent,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: () async {
                        Navigator.pop(ctx);
                        final prefs = await SharedPreferences.getInstance();
                        await prefs.setBool('is_first_time_user', true);
                        if (context.mounted) {
                          Navigator.pushAndRemoveUntil(
                            context,
                            MaterialPageRoute(builder: (_) => const OnboardingScreen()),
                            (route) => false,
                          );
                        }
                      },
                      child: const Text('Log Out', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
