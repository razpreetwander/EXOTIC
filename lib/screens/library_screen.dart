import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/audio_player_provider.dart';
import '../providers/music_library_provider.dart';
import '../providers/settings_provider.dart';
import '../theme/app_colors.dart';
import 'artist_profile_screen.dart';
import 'playlist_detail_screen.dart';
import '../models/playlist_model.dart';
import 'local_music_screen.dart';
import 'add_artist_screen.dart';
import 'create_playlist_screen.dart';

class LibraryScreen extends StatefulWidget {
  final VoidCallback? onOpenDrawer;
  const LibraryScreen({super.key, this.onOpenDrawer});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  String _selectedFilter = 'All'; // 'All', 'Playlists', 'Artists'
  bool _isGridView = false;
  String _sortBy = 'Recents';

  @override
  Widget build(BuildContext context) {
    final libraryProvider = Provider.of<MusicLibraryProvider>(context);
    final settings = Provider.of<SettingsProvider>(context);

    final likedSongs = libraryProvider.likedSongs;
    final userPlaylists = libraryProvider.userPlaylists;
    final userArtists = libraryProvider.userArtists;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Top Header: Avatar + "Your Library" + Search + Plus (+)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: widget.onOpenDrawer ?? () => Scaffold.of(context).openEndDrawer(),
                    child: CircleAvatar(
                      radius: 18,
                      backgroundColor: AppColors.primary,
                      child: Text(
                        settings.username.isNotEmpty ? settings.username[0].toUpperCase() : 'U',
                        style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 16),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Text(
                    'Your Library',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.search, color: AppColors.textPrimary, size: 26),
                    onPressed: () => _showLibrarySearchDialog(context, libraryProvider),
                  ),
                  IconButton(
                    icon: const Icon(Icons.add, color: AppColors.textPrimary, size: 28),
                    onPressed: () => _showPlusMenuModal(context),
                  ),
                ],
              ),
            ),

            // Filter Chips: Playlists, Artists
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Row(
                children: [
                  _buildFilterChip('Playlists'),
                  const SizedBox(width: 8),
                  _buildFilterChip('Artists'),
                ],
              ),
            ),

            const SizedBox(height: 8),

            // Sort Bar: ⇅ Recents (left) + Grid View toggle icon ⊞ (right)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GestureDetector(
                    onTap: () => _showSortOrderSheet(context),
                    child: Row(
                      children: [
                        const Icon(Icons.swap_vert, color: AppColors.textSecondary, size: 18),
                        const SizedBox(width: 6),
                        Text('$_sortBy', style: const TextStyle(color: AppColors.textSecondary, fontSize: 13, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(_isGridView ? Icons.view_list : Icons.grid_view, color: AppColors.textSecondary, size: 20),
                    onPressed: () {
                      setState(() {
                        _isGridView = !_isGridView;
                      });
                    },
                  ),
                ],
              ),
            ),

            // Vertical Content List
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  // 1. Liked Songs Pinned Item (Matching Screenshot 2)
                  if (_selectedFilter == 'All' || _selectedFilter == 'Playlists')
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(4),
                          gradient: const LinearGradient(
                            colors: [AppColors.primary, Color(0xFFE91E63)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                        child: const Icon(Icons.favorite, color: Colors.white, size: 26),
                      ),
                      title: const Row(
                        children: [
                          Text('Liked Songs', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                        ],
                      ),
                      subtitle: Row(
                        children: [
                          const Icon(Icons.push_pin, color: AppColors.primary, size: 12),
                          const SizedBox(width: 4),
                          Text('Playlist • (${likedSongs.length} songs)', style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                        ],
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => PlaylistDetailScreen(
                              playlist: Playlist(
                                id: 'liked_songs',
                                title: 'Liked Songs',
                                description: 'Your personal collection of favorite tracks',
                                coverUrl: 'https://images.unsplash.com/photo-1514525253161-7a46d19cd819?q=80&w=600',
                                genreTag: 'FAVORITES',
                                songs: likedSongs,
                              ),
                            ),
                          ),
                        );
                      },
                    ),

                  // 1B. Local Music Pinned Item (Classified: All Songs, Artists, Albums, Favorite Local)
                  if (_selectedFilter == 'All' || _selectedFilter == 'Playlists')
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(4),
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFF7A00), Color(0xFF9C27B0)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                        child: const Icon(Icons.folder_special, color: Colors.white, size: 26),
                      ),
                      title: const Row(
                        children: [
                          Text('Local Music', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                        ],
                      ),
                      subtitle: const Row(
                        children: [
                          Icon(Icons.phone_android, color: AppColors.primary, size: 12),
                          SizedBox(width: 4),
                          Text('Device Audio • All Songs, Artists, Albums', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                        ],
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const LocalMusicScreen(),
                          ),
                        );
                      },
                    ),

                  // 2. User Created Custom Playlists (starts empty, user adds via "Add playlist")
                  if (_selectedFilter == 'All' || _selectedFilter == 'Playlists')
                    ...userPlaylists.map((userPl) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: Image.network(
                              userPl.coverUrl,
                              width: 54,
                              height: 54,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(color: AppColors.surface, child: const Icon(Icons.queue_music, color: AppColors.primary)),
                            ),
                          ),
                          title: Text(userPl.title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                          subtitle: Text('Custom Playlist • (${userPl.songs.length} songs)', style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => PlaylistDetailScreen(playlist: userPl),
                              ),
                            );
                          },
                        )),

                  if (_selectedFilter == 'Playlists' && userPlaylists.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 40),
                      child: Center(
                        child: Column(
                          children: [
                            Icon(Icons.queue_music, color: Colors.white38, size: 48),
                            SizedBox(height: 12),
                            Text('No custom playlists yet', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                            SizedBox(height: 6),
                            Text('Tap "Add playlist" below to create one', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                          ],
                        ),
                      ),
                    ),

                  // 3. User Added Artists (starts empty, user adds via "Add artist")
                  if (_selectedFilter == 'All' || _selectedFilter == 'Artists')
                    ...userArtists.map((artist) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: CircleAvatar(
                            radius: 27,
                            backgroundColor: const Color(0xFF242424),
                            backgroundImage: (artist.imageUrl.isNotEmpty && !artist.imageUrl.contains('unsplash.com'))
                                ? NetworkImage(artist.imageUrl)
                                : null,
                            child: (artist.imageUrl.isEmpty || artist.imageUrl.contains('unsplash.com'))
                                ? Text(artist.name.isNotEmpty ? artist.name[0].toUpperCase() : 'A',
                                    style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 18))
                                : null,
                          ),
                          title: Text(artist.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                          subtitle: const Text('Artist', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => ArtistProfileScreen(artist: artist)),
                            );
                          },
                        )),

                  if (_selectedFilter == 'Artists' && userArtists.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 40),
                      child: Center(
                        child: Column(
                          children: [
                            Icon(Icons.people_outline, color: Colors.white38, size: 48),
                            SizedBox(height: 12),
                            Text('No followed artists yet', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                            SizedBox(height: 6),
                            Text('Tap "Add artist" below to follow your favorites', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                          ],
                        ),
                      ),
                    ),

                  const SizedBox(height: 20),

                  // 4. Exactly Three Working Action Tiles
                  _buildBottomActionTile(
                    Icons.person_add_alt_1_outlined,
                    'Add artist',
                    () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddArtistScreen())),
                  ),
                  _buildBottomActionTile(
                    Icons.playlist_add,
                    'Add playlist',
                    () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CreatePlaylistScreen())),
                  ),
                  _buildBottomActionTile(
                    Icons.file_download_outlined,
                    'Import music',
                    () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LocalMusicScreen())),
                  ),

                  const SizedBox(height: 100),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label) {
    final isSelected = _selectedFilter == label;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedFilter = isSelected ? 'All' : label;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? Colors.transparent : Colors.white12),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.black : Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
      ),
    );
  }

  Widget _buildBottomActionTile(IconData icon, String title, VoidCallback onTap) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
        width: 50,
        height: 50,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Icon(icon, color: AppColors.textSecondary, size: 24),
      ),
      title: Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
      onTap: onTap,
    );
  }

  void _showSortOrderSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E1F24),
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Sort by', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 12),
            ListTile(
              title: const Text('Recents', style: TextStyle(color: Colors.white)),
              trailing: _sortBy == 'Recents' ? const Icon(Icons.check, color: AppColors.primary) : null,
              onTap: () {
                setState(() => _sortBy = 'Recents');
                Navigator.pop(ctx);
              },
            ),
            ListTile(
              title: const Text('Recently Added', style: TextStyle(color: Colors.white)),
              trailing: _sortBy == 'Recently Added' ? const Icon(Icons.check, color: AppColors.primary) : null,
              onTap: () {
                setState(() => _sortBy = 'Recently Added');
                Navigator.pop(ctx);
              },
            ),
            ListTile(
              title: const Text('Alphabetical (A-Z)', style: TextStyle(color: Colors.white)),
              trailing: _sortBy == 'Alphabetical' ? const Icon(Icons.check, color: AppColors.primary) : null,
              onTap: () {
                setState(() => _sortBy = 'Alphabetical');
                Navigator.pop(ctx);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showLibrarySearchDialog(BuildContext context, MusicLibraryProvider lib) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E1F24),
        title: const Text('Search in Library', style: TextStyle(color: Colors.white, fontSize: 16)),
        content: TextField(
          onChanged: (val) => lib.setSearchQuery(val),
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: 'Filter playlists, artists, tracks...',
            hintStyle: TextStyle(color: Colors.white38),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Done', style: TextStyle(color: AppColors.primary))),
        ],
      ),
    );
  }

  /// Plus (+) Button Modal Bottom Sheet
  void _showPlusMenuModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E1F24),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildPlusMenuItem(
              icon: Icons.playlist_add,
              title: 'Playlist',
              subtitle: 'Create a playlist and add songs in full screen',
              onTap: () {
                Navigator.pop(ctx);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const CreatePlaylistScreen()));
              },
            ),
            const SizedBox(height: 16),
            _buildPlusMenuItem(
              icon: Icons.person_add_alt_1_outlined,
              title: 'Add artist',
              subtitle: 'Pick and follow favorite artists in your library',
              onTap: () {
                Navigator.pop(ctx);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const AddArtistScreen()));
              },
            ),
            const SizedBox(height: 16),
            _buildPlusMenuItem(
              icon: Icons.file_download_outlined,
              title: 'Import music',
              subtitle: 'Scan and browse local songs on your device',
              onTap: () {
                Navigator.pop(ctx);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const LocalMusicScreen()));
              },
            ),
            const SizedBox(height: 24),
            Align(
              alignment: Alignment.centerRight,
              child: GestureDetector(
                onTap: () => Navigator.pop(ctx),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: const BoxDecoration(color: Colors.white10, shape: BoxShape.circle),
                  child: const Icon(Icons.close, color: Colors.white, size: 24),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlusMenuItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              color: Colors.white10,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 2),
                Text(subtitle, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
