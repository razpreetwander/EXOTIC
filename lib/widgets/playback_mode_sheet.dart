import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../providers/audio_player_provider.dart';
import '../theme/app_colors.dart';

class PlaybackModeSheet extends StatelessWidget {
  const PlaybackModeSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => const PlaybackModeSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final player = Provider.of<AudioPlayerProvider>(context);
    final isShuffle = player.isShuffle;
    final loopState = player.loopState;

    // Detect currently active mode
    // Mode 1: Shuffle (isShuffle == true && loopState != loopOne)
    // Mode 2: Sequence (isShuffle == false && loopState == off)
    // Mode 3: Loop Queue (isShuffle == false && loopState == loopAll)
    // Mode 4: Repeat One (loopState == loopOne)
    final bool isShuffleActive = isShuffle && loopState != LoopState.loopOne;
    final bool isSequenceActive = !isShuffle && loopState == LoopState.off;
    final bool isLoopQueueActive = !isShuffle && loopState == LoopState.loopAll;
    final bool isRepeatOneActive = loopState == LoopState.loopOne;

    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF181818),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag indicator handle
          Center(
            child: Container(
              width: 38,
              height: 4,
              margin: const EdgeInsets.only(bottom: 18),
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.shuffle, color: AppColors.primary, size: 20),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    'Playback Mode',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Choose how your music plays',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                  ),
                ],
              ),
            ],
          ).animate().fadeIn(duration: 200.ms).slideY(begin: 0.1, end: 0),

          const SizedBox(height: 20),

          // 1. Shuffle Play Mode
          _buildModeOption(
            context: context,
            icon: Icons.shuffle,
            title: 'Shuffle Play',
            subtitle: 'Randomly shuffle tracks in your queue',
            isActive: isShuffleActive,
            onTap: () {
              player.setPlaybackMode(isShuffle: true, loopState: LoopState.loopAll);
              Navigator.pop(context);
              _showToast(context, 'Shuffle Play enabled 🔀');
            },
            index: 0,
          ),

          const SizedBox(height: 10),

          // 2. Sequence Play Mode
          _buildModeOption(
            context: context,
            icon: Icons.format_list_numbered,
            title: 'Sequence Play',
            subtitle: 'Play tracks in regular order, top to bottom',
            isActive: isSequenceActive,
            onTap: () {
              player.setPlaybackMode(isShuffle: false, loopState: LoopState.off);
              Navigator.pop(context);
              _showToast(context, 'Sequence Play enabled ➡️');
            },
            index: 1,
          ),

          const SizedBox(height: 10),

          // 3. Loop Entire Queue Mode
          _buildModeOption(
            context: context,
            icon: Icons.repeat,
            title: 'Repeat Queue',
            subtitle: 'Loop entire playlist continuously in order',
            isActive: isLoopQueueActive,
            onTap: () {
              player.setPlaybackMode(isShuffle: false, loopState: LoopState.loopAll);
              Navigator.pop(context);
              _showToast(context, 'Repeat Queue enabled 🔄');
            },
            index: 2,
          ),

          const SizedBox(height: 10),

          // 4. Repeat One Mode
          _buildModeOption(
            context: context,
            icon: Icons.repeat_one,
            title: 'On Repeat (Repeat One)',
            subtitle: 'Keep repeating the current song endlessly',
            isActive: isRepeatOneActive,
            onTap: () {
              player.setPlaybackMode(isShuffle: false, loopState: LoopState.loopOne);
              Navigator.pop(context);
              _showToast(context, 'Repeat One enabled 🔂');
            },
            index: 3,
          ),
        ],
      ),
    );
  }

  Widget _buildModeOption({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isActive,
    required VoidCallback onTap,
    required int index,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: isActive ? AppColors.primary.withValues(alpha: 0.12) : const Color(0xFF222222),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isActive ? AppColors.primary : Colors.white10,
              width: isActive ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isActive ? AppColors.primary : const Color(0xFF2E2E2E),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  icon,
                  color: isActive ? Colors.black : Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: isActive ? AppColors.primary : Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: isActive ? Colors.white70 : AppColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              if (isActive)
                const Icon(Icons.check_circle, color: AppColors.primary, size: 20)
              else
                const Icon(Icons.chevron_right, color: Colors.white24, size: 18),
            ],
          ),
        ),
      ),
    ).animate().fadeIn(delay: (60 * index).ms, duration: 240.ms).slideX(begin: 0.05, end: 0);
  }

  void _showToast(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black)),
        backgroundColor: AppColors.primary,
        duration: const Duration(seconds: 1),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}
