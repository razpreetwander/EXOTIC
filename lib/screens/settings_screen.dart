import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../providers/settings_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/device_picker_sheet.dart';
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
            // Header: Back Arrow (if can pop) + Settings Title + Search Icon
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
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.search, color: Colors.white, size: 24),
                    onPressed: () => _showSearchSheet(context, settings),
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
                  const SizedBox(height: 8),

                  // 1. Account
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

                  // Music Preferences & Onboarding
                  _buildSettingTile(
                    icon: Icons.tune,
                    title: 'Music taste & preferences',
                    subtitle: 'Choose preferred languages & favorite artists',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const OnboardingScreen(isResetMode: true),
                        ),
                      );
                    },
                  ),

                  // 2. Content & Display
                  _buildSettingTile(
                    icon: Icons.music_note_outlined,
                    title: 'Content and display',
                    subtitle: 'Visualizer (${settings.canvasVisualizer ? 'ON' : 'OFF'}) • Language: ${settings.appLanguage}',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const ContentDisplaySettingsScreen()),
                      );
                    },
                  ),

                  // 3. Privacy & Social
                  _buildSettingTile(
                    icon: Icons.lock_outline,
                    title: 'Privacy and social',
                    subtitle: settings.privateSession
                        ? 'Private session ON (History Hidden)'
                        : 'Private session • Public playlists',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const PrivacySettingsScreen()),
                      );
                    },
                  ),

                  // 4. Playback
                  _buildSettingTile(
                    icon: Icons.volume_up_outlined,
                    title: 'Playback',
                    subtitle: 'Equalizer • Gapless (${settings.gaplessPlayback ? 'ON' : 'OFF'}) • Crossfade (${settings.crossfadeDuration.toInt()}s)',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const PlaybackSettingsScreen()),
                      );
                    },
                  ),

                  // 5. Notifications
                  _buildSettingTile(
                    icon: Icons.notifications_none_outlined,
                    title: 'Notifications',
                    subtitle: 'Push Alerts (${settings.pushNotifications ? 'ON' : 'OFF'}) • Music updates',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const NotificationSettingsScreen()),
                      );
                    },
                  ),

                  // 6. Apps & Devices
                  _buildSettingTile(
                    icon: Icons.devices_outlined,
                    title: 'Apps and devices',
                    subtitle: 'Bluetooth • Connect audio output',
                    onTap: () => _showDevicesSheet(context),
                  ),

                  // 7. Data-Saving & Offline
                  _buildSettingTile(
                    icon: Icons.arrow_circle_down_outlined,
                    title: 'Data-saving and offline',
                    subtitle: 'Data Saver (${settings.dataSaver ? 'ON' : 'OFF'}) • Cache: ${settings.cacheSizeMb.toStringAsFixed(1)} MB',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const DataSaverSettingsScreen()),
                      );
                    },
                  ),

                  // 8. Streaming Configuration
                  _buildSettingTile(
                    icon: Icons.bar_chart_outlined,
                    title: 'Streaming configuration',
                    subtitle: 'Stream: ${settings.audioQuality}',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const StreamingConfigurationScreen()),
                      );
                    },
                  ),

                  // 9. About & Support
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

                  const SizedBox(height: 24),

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

  Widget _buildSettingTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 4),
      leading: Icon(icon, color: Colors.white, size: 26),
      title: Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
      subtitle: Text(subtitle, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
      trailing: const Icon(Icons.chevron_right, color: Colors.white54, size: 20),
      onTap: onTap,
    );
  }

  void _showDevicesSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const DevicePickerSheet(),
    );
  }

  void _showSearchSheet(BuildContext context, SettingsProvider settings) {
    final searchController = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF181818),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(ctx).viewInsets.bottom,
          top: 16,
          left: 16,
          right: 16,
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const Text(
                'Search Settings',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: searchController,
                autofocus: true,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'e.g. equalizer, stream quality, account, cache...',
                  hintStyle: const TextStyle(color: Colors.white38),
                  prefixIcon: const Icon(Icons.search, color: AppColors.primary),
                  filled: true,
                  fillColor: const Color(0xFF222222),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
                onSubmitted: (val) {
                  final query = val.trim().toLowerCase();
                  Navigator.pop(ctx);
                  if (query.contains('equalizer') || query.contains('eq') || query.contains('playback')) {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const PlaybackSettingsScreen()));
                  } else if (query.contains('quality') || query.contains('audio') || query.contains('stream')) {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const StreamingConfigurationScreen()));
                  } else if (query.contains('account') || query.contains('user') || query.contains('profile')) {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const AccountSettingsScreen()));
                  } else if (query.contains('cache') || query.contains('data') || query.contains('storage')) {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const DataSaverSettingsScreen()));
                  } else if (query.contains('device') || query.contains('bluetooth')) {
                    _showDevicesSheet(context);
                  } else if (query.contains('privacy') || query.contains('social')) {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const PrivacySettingsScreen()));
                  } else if (query.contains('notif')) {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationSettingsScreen()));
                  } else if (query.contains('about') || query.contains('version')) {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const AboutSettingsScreen()));
                  } else {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const PlaybackSettingsScreen()));
                  }
                },
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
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
