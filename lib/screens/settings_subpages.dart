import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../providers/settings_provider.dart';
import '../providers/music_library_provider.dart';
import '../theme/app_colors.dart';
import '../services/notification_service.dart';
import '../widgets/equalizer_sheet.dart';
import 'onboarding_screen.dart';

// ==========================================
// 1. ACCOUNT SETTINGS SCREEN
// ==========================================
class AccountSettingsScreen extends StatefulWidget {
  const AccountSettingsScreen({super.key});

  @override
  State<AccountSettingsScreen> createState() => _AccountSettingsScreenState();
}

class _AccountSettingsScreenState extends State<AccountSettingsScreen> {
  late TextEditingController _usernameController;
  late TextEditingController _emailController;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final settings = Provider.of<SettingsProvider>(context, listen: false);
    _usernameController = TextEditingController(text: settings.username);
    _emailController = TextEditingController(text: settings.email);
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = Provider.of<SettingsProvider>(context);
    final library = Provider.of<MusicLibraryProvider>(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Account',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20),
        ),
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        children: [
          // Profile Avatar Card
          Center(
            child: Stack(
              alignment: Alignment.bottomRight,
              children: [
                Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: AppColors.primaryGradient,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.35),
                        blurRadius: 16,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      settings.username.isNotEmpty ? settings.username[0].toUpperCase() : 'U',
                      style: const TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.w900,
                        fontSize: 42,
                      ),
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(
                    color: Color(0xFF1E1F24),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.verified, color: AppColors.primary, size: 22),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: Text(
              settings.username,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 20,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Center(
            child: Text(
              settings.email,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(height: 28),

          // Edit Profile Details Form
          const Text(
            'PROFILE DETAILS',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF181818),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white10),
            ),
            child: Column(
              children: [
                TextField(
                  controller: _usernameController,
                  style: const TextStyle(color: Colors.white, fontSize: 15),
                  decoration: InputDecoration(
                    labelText: 'Username',
                    labelStyle: const TextStyle(color: Colors.white60),
                    prefixIcon: const Icon(Icons.person_outline, color: AppColors.primary, size: 22),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Colors.white12),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.primary),
                    ),
                    filled: true,
                    fillColor: const Color(0xFF222222),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _emailController,
                  style: const TextStyle(color: Colors.white, fontSize: 15),
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: 'Email Address',
                    labelStyle: const TextStyle(color: Colors.white60),
                    prefixIcon: const Icon(Icons.mail_outline, color: AppColors.primary, size: 22),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Colors.white12),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.primary),
                    ),
                    filled: true,
                    fillColor: const Color(0xFF222222),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.black,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      elevation: 0,
                    ),
                    onPressed: _isSaving
                        ? null
                        : () async {
                            final user = _usernameController.text.trim();
                            final email = _emailController.text.trim();
                            if (user.isEmpty) return;

                            setState(() => _isSaving = true);
                            await settings.setUsername(user);
                            if (email.isNotEmpty) {
                              await settings.setEmail(email);
                            }
                            setState(() => _isSaving = false);

                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Profile updated successfully!')),
                              );
                            }
                          },
                    child: _isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black),
                          )
                        : const Text(
                            'Save Profile Changes',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Plan & Service Details
          const Text(
            'SUBSCRIPTION & FEATURES',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF181818),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white10),
            ),
            child: Column(
              children: [
                _buildInfoRow(
                  icon: Icons.check_circle_outline,
                  title: 'Plan Tier',
                  value: 'Standard Free Forever',
                  color: AppColors.primary,
                ),
                const Divider(color: Colors.white10, height: 20),
                _buildInfoRow(
                  icon: Icons.block,
                  title: 'Advertisements',
                  value: 'Zero Ads',
                ),
                const Divider(color: Colors.white10, height: 20),
                _buildInfoRow(
                  icon: Icons.music_note,
                  title: 'Audio Bitrate',
                  value: 'HD',
                ),
                const Divider(color: Colors.white10, height: 20),
                _buildInfoRow(
                  icon: Icons.skip_next,
                  title: 'Skips & Shuffles',
                  value: 'Unlimited',
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Library Statistics
          const Text(
            'LIBRARY STATS',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF181818),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white10),
            ),
            child: Column(
              children: [
                _buildInfoRow(
                  icon: Icons.favorite,
                  title: 'Liked Songs',
                  value: '${library.likedSongs.length}',
                  color: AppColors.primary,
                ),
                const Divider(color: Colors.white10, height: 20),
                _buildInfoRow(
                  icon: Icons.playlist_play,
                  title: 'Custom Playlists',
                  value: '${library.userPlaylists.length}',
                ),
                const Divider(color: Colors.white10, height: 20),
                _buildInfoRow(
                  icon: Icons.people_outline,
                  title: 'Followed Artists',
                  value: '${library.userArtists.length}',
                ),
              ],
            ),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String title,
    required String value,
    Color? color,
  }) {
    return Row(
      children: [
        Icon(icon, color: color ?? Colors.white70, size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: color ?? Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
      ],
    );
  }
}

// ==========================================
// 2. CONTENT & DISPLAY SETTINGS SCREEN
// ==========================================
class ContentDisplaySettingsScreen extends StatelessWidget {
  const ContentDisplaySettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = Provider.of<SettingsProvider>(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Content & Display',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20),
        ),
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        children: [
          const Text(
            'VISUAL EXPERIENCE',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFF181818),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white10),
            ),
            child: Column(
              children: [
                SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  title: const Text(
                    'Canvas Visualizer',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 15),
                  ),
                  subtitle: const Text(
                    'Show live animated audio visualizer spectrum on the now playing screen',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                  ),
                  value: settings.canvasVisualizer,
                  activeTrackColor: AppColors.primary,
                  activeColor: Colors.white,
                  onChanged: (val) => settings.toggleCanvasVisualizer(val),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          const Text(
            'CONTENT FILTERING',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFF181818),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white10),
            ),
            child: Column(
              children: [
                SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  title: const Text(
                    'Allow Explicit Content',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 15),
                  ),
                  subtitle: const Text(
                    'Play tracks with explicit lyrics tags',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                  ),
                  value: settings.showExplicitContent,
                  activeTrackColor: AppColors.primary,
                  activeColor: Colors.white,
                  onChanged: (val) => settings.toggleExplicitContent(val),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          const Text(
            'APP LANGUAGE',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFF181818),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white10),
            ),
            child: Column(
              children: [
                _buildLanguageTile(context, settings, 'English'),
                const Divider(color: Colors.white10, height: 1),
                _buildLanguageTile(context, settings, 'Hindi'),
                const Divider(color: Colors.white10, height: 1),
                _buildLanguageTile(context, settings, 'Punjabi'),
                const Divider(color: Colors.white10, height: 1),
                _buildLanguageTile(context, settings, 'Spanish'),
                const Divider(color: Colors.white10, height: 1),
                _buildLanguageTile(context, settings, 'French'),
              ],
            ),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildLanguageTile(BuildContext context, SettingsProvider settings, String lang) {
    final isSelected = settings.appLanguage == lang;
    return ListTile(
      title: Text(
        lang,
        style: TextStyle(
          color: isSelected ? AppColors.primary : Colors.white,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
          fontSize: 14,
        ),
      ),
      trailing: isSelected
          ? const Icon(Icons.check_circle, color: AppColors.primary, size: 20)
          : null,
      onTap: () {
        settings.setAppLanguage(lang);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('App language changed to $lang')),
        );
      },
    );
  }
}

// ==========================================
// 3. PRIVACY & SOCIAL SETTINGS SCREEN
// ==========================================
class PrivacySettingsScreen extends StatelessWidget {
  const PrivacySettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = Provider.of<SettingsProvider>(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Privacy & Social',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20),
        ),
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        children: [
          const Text(
            'LISTENING PRIVACY',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFF181818),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white10),
            ),
            child: Column(
              children: [
                SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  title: const Text(
                    'Private Session',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 15),
                  ),
                  subtitle: const Text(
                    'Temporarily pause logging your playback to recently played history and recommendations',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                  ),
                  value: settings.privateSession,
                  activeTrackColor: AppColors.primary,
                  activeColor: Colors.white,
                  onChanged: (val) => settings.togglePrivateSession(val),
                ),
                const Divider(color: Colors.white10, height: 1),
                SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  title: const Text(
                    'Share Listening Activity',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 15),
                  ),
                  subtitle: const Text(
                    'Show your top played tracks and public playlists on your profile',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                  ),
                  value: settings.listeningActivity,
                  activeTrackColor: AppColors.primary,
                  activeColor: Colors.white,
                  onChanged: (val) => settings.toggleListeningActivity(val),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          const Text(
            'DATA & RECOMMENDATIONS',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFF181818),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white10),
            ),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.history, color: AppColors.primary),
                  title: const Text(
                    'Clear Search History',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                  subtitle: const Text(
                    'Removes all recent search queries from the search screen',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 11),
                  ),
                  trailing: const Icon(Icons.chevron_right, color: Colors.white38),
                  onTap: () async {
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.remove('search_history');
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Search history cleared!')),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }
}

// ==========================================
// 4. PLAYBACK SETTINGS SCREEN
// ==========================================
class PlaybackSettingsScreen extends StatelessWidget {
  const PlaybackSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = Provider.of<SettingsProvider>(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Playback',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20),
        ),
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        children: [
          // Equalizer Tile
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFF181818),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white10),
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              leading: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.graphic_eq, color: AppColors.primary, size: 24),
              ),
              title: const Text(
                '10-Band Audio Equalizer',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
              ),
              subtitle: const Text(
                'Customize frequency bands, bass boost, and audio presets',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
              trailing: const Icon(Icons.chevron_right, color: Colors.white54),
              onTap: () {
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (_) => const EqualizerSheet(),
                );
              },
            ),
          ),
          const SizedBox(height: 24),

          const Text(
            'AUDIO TRANSITIONS & FLOW',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFF181818),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white10),
            ),
            child: Column(
              children: [
                SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  title: const Text(
                    'Gapless Playback',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 15),
                  ),
                  subtitle: const Text(
                    'Eliminate pause and silence between consecutive tracks',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                  ),
                  value: settings.gaplessPlayback,
                  activeTrackColor: AppColors.primary,
                  activeColor: Colors.white,
                  onChanged: (val) => settings.toggleGapless(val),
                ),
                const Divider(color: Colors.white10, height: 1),
                SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  title: const Text(
                    'Autoplay Similar Songs',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 15),
                  ),
                  subtitle: const Text(
                    'Keep the music playing with smart recommendations when your queue reaches the end',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                  ),
                  value: settings.autoplay,
                  activeTrackColor: AppColors.primary,
                  activeColor: Colors.white,
                  onChanged: (val) => settings.toggleAutoplay(val),
                ),
                const Divider(color: Colors.white10, height: 1),
                SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  title: const Text(
                    'Audio Normalization',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 15),
                  ),
                  subtitle: const Text(
                    'Maintains consistent volume levels across different songs and albums',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                  ),
                  value: settings.audioNormalization,
                  activeTrackColor: AppColors.primary,
                  activeColor: Colors.white,
                  onChanged: (val) => settings.toggleAudioNormalization(val),
                ),
                const Divider(color: Colors.white10, height: 1),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Crossfade Duration',
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 15),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '${settings.crossfadeDuration.toInt()}s',
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Allows overlap between ending and incoming track for smooth crossfade',
                        style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                      ),
                      const SizedBox(height: 8),
                      Slider(
                        value: settings.crossfadeDuration,
                        min: 0.0,
                        max: 12.0,
                        divisions: 12,
                        activeColor: AppColors.primary,
                        inactiveColor: Colors.white24,
                        onChanged: (val) => settings.setCrossfade(val),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }
}

// ==========================================
// 5. NOTIFICATION SETTINGS SCREEN
// ==========================================
class NotificationSettingsScreen extends StatelessWidget {
  const NotificationSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = Provider.of<SettingsProvider>(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Notifications',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20),
        ),
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        children: [
          const Text(
            'ALERTS & DISCOVERY',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFF181818),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white10),
            ),
            child: Column(
              children: [
                SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  title: const Text(
                    'Push Notifications',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 15),
                  ),
                  subtitle: const Text(
                    'Get notified about new releases from followed artists and weekly playlists',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                  ),
                  value: settings.pushNotifications,
                  activeTrackColor: AppColors.primary,
                  activeColor: Colors.white,
                  onChanged: (val) => settings.toggleNotifications(val),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          const Text(
            'SYSTEM PLAYBACK INTEGRATION',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF181818),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: const [
                    Icon(Icons.tune, color: AppColors.primary, size: 22),
                    SizedBox(width: 10),
                    Text(
                      'Android Quick Settings & Lockscreen',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'EXOTIC is connected directly into modern Android Quick Settings Media Controls (under the Wi-Fi/data toggles) and Lockscreen with previous, play/pause, next buttons, and live seeking scrub bar.',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 12, height: 1.4),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.check_circle, color: AppColors.primary, size: 16),
                      SizedBox(width: 8),
                      Text(
                        'MediaSessionCompat Active',
                        style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }
}

// ==========================================
// 6. DATA-SAVING & OFFLINE SETTINGS SCREEN
// ==========================================
class DataSaverSettingsScreen extends StatefulWidget {
  const DataSaverSettingsScreen({super.key});

  @override
  State<DataSaverSettingsScreen> createState() => _DataSaverSettingsScreenState();
}

class _DataSaverSettingsScreenState extends State<DataSaverSettingsScreen> {
  bool _isClearing = false;

  @override
  Widget build(BuildContext context) {
    final settings = Provider.of<SettingsProvider>(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Data-saving & Offline',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20),
        ),
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        children: [
          const Text(
            'DATA USAGE',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFF181818),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white10),
            ),
            child: Column(
              children: [
                SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  title: const Text(
                    'Data Saver Mode',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 15),
                  ),
                  subtitle: const Text(
                    'Sets audio stream to standard bitrate when connected to mobile cellular data',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                  ),
                  value: settings.dataSaver,
                  activeTrackColor: AppColors.primary,
                  activeColor: Colors.white,
                  onChanged: (val) => settings.toggleDataSaver(val),
                ),
                const Divider(color: Colors.white10, height: 1),
                SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  title: const Text(
                    'Download over Wi-Fi only',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 15),
                  ),
                  subtitle: const Text(
                    'Save cellular data quota by only caching audio streams when Wi-Fi is active',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                  ),
                  value: settings.downloadWifiOnly,
                  activeTrackColor: AppColors.primary,
                  activeColor: Colors.white,
                  onChanged: (val) => settings.toggleDownloadWifiOnly(val),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          const Text(
            'OFFLINE STORAGE & CACHE',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF181818),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white10),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: const [
                        Icon(Icons.storage, color: AppColors.primary, size: 22),
                        SizedBox(width: 10),
                        Text(
                          'Temporary Audio Cache',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14),
                        ),
                      ],
                    ),
                    Text(
                      '${settings.cacheSizeMb.toStringAsFixed(1)} MB',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Local audio cache makes repeated song plays instant without re-downloading. Clearing cache frees space without losing liked songs.',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 12, height: 1.4),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 42,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white24),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    icon: _isClearing
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.cleaning_services, size: 18),
                    label: Text(
                      _isClearing ? 'Clearing...' : 'Clear Cached Audio Files',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                    onPressed: _isClearing
                        ? null
                        : () async {
                            setState(() => _isClearing = true);
                            final cleared = await settings.clearCache();
                            setState(() => _isClearing = false);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Cleared ${cleared.toStringAsFixed(1)} MB of cache!')),
                              );
                            }
                          },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }
}

// ==========================================
// 7. STREAMING CONFIGURATION SCREEN
// ==========================================
class StreamingConfigurationScreen extends StatelessWidget {
  const StreamingConfigurationScreen({super.key});

  static const List<Map<String, String>> qualities = [
    {
      'title': 'Ultra HD Master Fidelity',
      'subtitle': 'HD Lossless Quality • JioSaavn Direct Master Stream',
      'id': 'Ultra HD Master Fidelity',
    },
    {
      'title': 'High Fidelity AAC',
      'subtitle': '256 kbps High Definition • Crisp vocals & balanced bass',
      'id': 'High Fidelity AAC',
    },
    {
      'title': 'Standard Fidelity',
      'subtitle': '160 kbps Balanced • Optimized for low mobile data usage',
      'id': 'Standard Fidelity',
    },
    {
      'title': 'Automatic Adaptive Stream',
      'subtitle': 'Dynamically shifts quality based on network speed',
      'id': 'Automatic Adaptive Stream',
    },
  ];

  @override
  Widget build(BuildContext context) {
    final settings = Provider.of<SettingsProvider>(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Streaming Configuration',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20),
        ),
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        children: [
          const Text(
            'AUDIO STREAM RESOLUTION',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFF181818),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white10),
            ),
            child: Column(
              children: qualities.asMap().entries.map((entry) {
                final index = entry.key;
                final q = entry.value;
                final isSelected = settings.audioQuality == q['id'];

                return Column(
                  children: [
                    if (index > 0) const Divider(color: Colors.white10, height: 1),
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      title: Text(
                        q['title']!,
                        style: TextStyle(
                          color: isSelected ? AppColors.primary : Colors.white,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                      subtitle: Text(
                        q['subtitle']!,
                        style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                      ),
                      trailing: isSelected
                          ? const Icon(Icons.check_circle, color: AppColors.primary, size: 22)
                          : const Icon(Icons.radio_button_unchecked, color: Colors.white30, size: 22),
                      onTap: () {
                        settings.setAudioQuality(q['id']!);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Audio stream set to: ${q['title']}')),
                        );
                      },
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }
}

// ==========================================
// 8. ABOUT & SUPPORT SETTINGS SCREEN
// ==========================================
class AboutSettingsScreen extends StatelessWidget {
  const AboutSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'About & Support',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20),
        ),
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        children: [
          Center(
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.25),
                    blurRadius: 20,
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: Image.asset('assets/images/app_logo.png', fit: BoxFit.cover),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Center(
            child: Text(
              'EXOTIC MUSIC',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 22,
                letterSpacing: 1.5,
              ),
            ),
          ),
          const SizedBox(height: 4),
          const Center(
            child: Text(
              'Version 1.0.0 (Production Release)',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
          ),
          const SizedBox(height: 28),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF181818),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white10),
            ),
            child: Column(
              children: [
                _buildAboutRow('Engine', 'Pure JioSaavn HD Audio Core'),
                const Divider(color: Colors.white10, height: 20),
                _buildAboutRow('Cost', '100% Free Forever'),
                const Divider(color: Colors.white10, height: 20),
                _buildAboutRow('Ads', 'Zero Ads • Clean Listening Experience'),
                const Divider(color: Colors.white10, height: 20),
                _buildAboutRow('Playback', 'Unlimited Skips & Shuffles'),
                const Divider(color: Colors.white10, height: 20),
                _buildAboutRow('System Player', 'Android Quick Settings & Lockscreen Native'),
              ],
            ),
          ),
          const SizedBox(height: 24),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF181818),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  'About EXOTIC',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                ),
                SizedBox(height: 8),
                Text(
                  'EXOTIC brings you a modern, ultra-fast streaming experience tailored for worldwide music with high fidelity HD audio, synchronized lyrics, customized equalization, and seamless Android media controls.',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 13, height: 1.5),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Official Web Portals & Policies
          const Text(
            'OFFICIAL WEB PORTALS & POLICIES',
            style: TextStyle(
              color: AppColors.primary,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFF181818),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white10),
            ),
            child: Column(
              children: [
                _buildWebTile(
                  icon: Icons.cloud_upload_outlined,
                  title: 'Free Music Distribution',
                  url: 'https://exoticmusic.xsupreme.world/free-distribution.html',
                ),
                const Divider(color: Colors.white10, height: 1),
                _buildWebTile(
                  icon: Icons.language,
                  title: 'Our Website',
                  url: 'https://exoticmusic.xsupreme.world',
                ),
                const Divider(color: Colors.white10, height: 1),
                _buildWebTile(
                  icon: Icons.business_outlined,
                  title: 'About Us',
                  url: 'https://exoticmusic.xsupreme.world/about.html',
                ),
                const Divider(color: Colors.white10, height: 1),
                _buildWebTile(
                  icon: Icons.support_agent_outlined,
                  title: 'Contact Us',
                  url: 'https://exoticmusic.xsupreme.world/contact.html',
                ),
                const Divider(color: Colors.white10, height: 1),
                _buildWebTile(
                  icon: Icons.privacy_tip_outlined,
                  title: 'Privacy Policy',
                  url: 'https://exoticmusic.xsupreme.world/privacy-policy.html',
                ),
                const Divider(color: Colors.white10, height: 1),
                _buildWebTile(
                  icon: Icons.description_outlined,
                  title: 'Terms of Use',
                  url: 'https://exoticmusic.xsupreme.world/terms.html',
                ),
                const Divider(color: Colors.white10, height: 1),
                _buildWebTile(
                  icon: Icons.delete_forever_outlined,
                  title: 'Data & Account Deletion',
                  url: 'https://exoticmusic.xsupreme.world/data-deletion.html',
                ),
              ],
            ),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildWebTile({required IconData icon, required String title, required String url}) {
    return ListTile(
      dense: true,
      leading: Icon(icon, color: Colors.white70, size: 20),
      title: Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
      trailing: const Icon(Icons.open_in_new, color: Colors.white38, size: 16),
      onTap: () => NotificationService.openUrl(url),
    );
  }

  Widget _buildAboutRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
        Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
      ],
    );
  }
}
