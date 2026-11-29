import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/audio_player_provider.dart';
import '../providers/music_library_provider.dart';
import '../providers/settings_provider.dart';
import '../theme/app_colors.dart';
import 'artist_profile_screen.dart';
import 'playlist_detail_screen.dart';
import '../models/playlist_model.dart';
import '../models/song_model.dart';
import '../models/artist_model.dart';
import 'local_music_screen.dart';
import 'add_artist_screen.dart';
import 'create_playlist_screen.dart';
import '../services/saavn_api_service.dart';

class LibraryScreen extends StatefulWidget {
  final VoidCallback? onOpenDrawer;
  const LibraryScreen({super.key, this.onOpenDrawer});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  String _selectedFilter = 'All'; // 'All', 'Playlists', 'Artists'
  bool _isGridView = false;
  String _sortBy = 'Recently Added';

  @override
  Widget build(BuildContext context) {
    final libraryProvider = Provider.of<MusicLibraryProvider>(context);
    final settings = Provider.of<SettingsProvider>(context);

    final likedSongs = libraryProvider.likedSongs;
    var userPlaylists = List<Playlist>.from(libraryProvider.userPlaylists);
    var userArtists = List<Artist>.from(libraryProvider.userArtists);

    if (_sortBy == 'Alphabetical (A-Z)' || _sortBy == 'Alphabetical') {
      userPlaylists.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
      userArtists.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    }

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

            // Sort Bar: ⇅ Recents / Recently Added (left) + Grid View toggle icon ⊞ (right)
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
                        Text(
                          _sortBy,
                          style: const TextStyle(color: AppColors.textSecondary, fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: child),
                      child: Icon(
                        _isGridView ? Icons.view_list : Icons.grid_view,
                        key: ValueKey<bool>(_isGridView),
                        color: AppColors.textSecondary,
                        size: 22,
                      ),
                    ),
                    onPressed: () {
                      setState(() {
                        _isGridView = !_isGridView;
                      });
                    },
                  ),
                ],
              ),
            ),

            // Main Content: Animated Switcher between List and Grid Views
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 280),
                switchInCurve: Curves.easeInOut,
                switchOutCurve: Curves.easeInOut,
                transitionBuilder: (Widget child, Animation<double> animation) {
                  return FadeTransition(opacity: animation, child: child);
                },
                child: _isGridView
                    ? _buildGridView(
                        likedSongs: likedSongs,
                        userPlaylists: userPlaylists,
                        userArtists: userArtists,
                      )
                    : _buildListView(
                        likedSongs: likedSongs,
                        userPlaylists: userPlaylists,
                        userArtists: userArtists,
                      ),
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

  /// 1. Classic Vertical List View
  Widget _buildListView({
    required List<Song> likedSongs,
    required List<Playlist> userPlaylists,
    required List<Artist> userArtists,
  }) {
    final libraryProvider = Provider.of<MusicLibraryProvider>(context, listen: false);
    return ListView(
      key: const ValueKey('library_list_view'),
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      children: [
        // 1. Liked Songs Pinned Item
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
            title: const Text('Liked Songs', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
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

        // 2. Local Music Pinned Item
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
            title: const Text('Local Music', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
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

        // 3. User Custom Playlists
        if (_selectedFilter == 'All' || _selectedFilter == 'Playlists')
          ...userPlaylists.map(
            (userPl) => ListTile(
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
              onLongPress: () => _showDeletePlaylistSheet(context, userPl, libraryProvider),
            ),
          ),

        // 4. User Artists
        if (_selectedFilter == 'All' || _selectedFilter == 'Artists')
          ...userArtists.map((artist) {
            final artPic = SaavnApiService.hasCuratedArtistPic(artist.name)
                ? SaavnApiService.getCuratedArtistPic(artist.name)
                : (artist.imageUrl.isNotEmpty && !artist.imageUrl.contains('unsplash.com') ? artist.imageUrl : '');
            return ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                radius: 27,
                backgroundColor: const Color(0xFF242424),
                backgroundImage: artPic.isNotEmpty ? NetworkImage(artPic) : null,
                child: artPic.isEmpty
                    ? Text(
                        artist.name.isNotEmpty ? artist.name[0].toUpperCase() : 'A',
                        style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 18),
                      )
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
              onLongPress: () => _showRemoveArtistSheet(context, artist, libraryProvider),
            );
          }),

        const SizedBox(height: 20),

        // 5. Action Tiles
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
    );
  }

  /// 2. Grid View Layout (Spotify Style 2-Column Grid)
  Widget _buildGridView({
    required List<Song> likedSongs,
    required List<Playlist> userPlaylists,
    required List<Artist> userArtists,
  }) {
    final libraryProvider = Provider.of<MusicLibraryProvider>(context, listen: false);
    List<Widget> gridCards = [];

    // 1. Liked Songs Grid Card
    if (_selectedFilter == 'All' || _selectedFilter == 'Playlists') {
      gridCards.add(
        _buildGridItem(
          title: 'Liked Songs',
          subtitle: 'Playlist • (${likedSongs.length} songs)',
          imageWidget: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              gradient: const LinearGradient(
                colors: [AppColors.primary, Color(0xFFE91E63)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: const Center(
              child: Icon(Icons.favorite, color: Colors.white, size: 48),
            ),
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
      );
    }

    // 2. Local Music Grid Card
    if (_selectedFilter == 'All' || _selectedFilter == 'Playlists') {
      gridCards.add(
        _buildGridItem(
          title: 'Local Music',
          subtitle: 'Device Audio',
          imageWidget: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              gradient: const LinearGradient(
                colors: [Color(0xFFFF7A00), Color(0xFF9C27B0)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: const Center(
              child: Icon(Icons.folder_special, color: Colors.white, size: 48),
            ),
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
      );
    }

    // 3. User Playlists Grid Cards
    if (_selectedFilter == 'All' || _selectedFilter == 'Playlists') {
      for (final pl in userPlaylists) {
        gridCards.add(
          _buildGridItem(
            title: pl.title,
            subtitle: 'Playlist • (${pl.songs.length} songs)',
            imageWidget: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                pl.coverUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  color: AppColors.surface,
                  child: const Center(child: Icon(Icons.queue_music, color: AppColors.primary, size: 40)),
                ),
              ),
            ),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => PlaylistDetailScreen(playlist: pl),
                ),
              );
            },
            onLongPress: () => _showDeletePlaylistSheet(context, pl, libraryProvider),
          ),
        );
      }
    }

    // 4. User Artists Grid Cards
    if (_selectedFilter == 'All' || _selectedFilter == 'Artists') {
      for (final artist in userArtists) {
        final artPic = SaavnApiService.hasCuratedArtistPic(artist.name)
            ? SaavnApiService.getCuratedArtistPic(artist.name)
            : (artist.imageUrl.isNotEmpty && !artist.imageUrl.contains('unsplash.com') ? artist.imageUrl : '');
        gridCards.add(
          _buildGridItem(
            title: artist.name,
            subtitle: 'Artist',
            isCircular: true,
            imageWidget: Center(
              child: CircleAvatar(
                radius: 65,
                backgroundColor: const Color(0xFF242424),
                backgroundImage: artPic.isNotEmpty ? NetworkImage(artPic) : null,
                child: artPic.isEmpty
                    ? Text(
                        artist.name.isNotEmpty ? artist.name[0].toUpperCase() : 'A',
                        style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 36),
                      )
                    : null,
              ),
            ),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => ArtistProfileScreen(artist: artist)),
              );
            },
            onLongPress: () => _showRemoveArtistSheet(context, artist, libraryProvider),
          ),
        );
      }
    }

    return ListView(
      key: const ValueKey('library_grid_view'),
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      children: [
        if (gridCards.isNotEmpty)
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            crossAxisSpacing: 14,
            mainAxisSpacing: 16,
            childAspectRatio: 0.78,
            children: gridCards,
          ),
        const SizedBox(height: 24),
        // Action tiles below grid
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
    );
  }

  Widget _buildGridItem({
    required String title,
    required String subtitle,
    required Widget imageWidget,
    required VoidCallback onTap,
    VoidCallback? onLongPress,
    bool isCircular = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Column(
        crossAxisAlignment: isCircular ? CrossAxisAlignment.center : CrossAxisAlignment.start,
        children: [
          Expanded(
            child: AspectRatio(
              aspectRatio: 1.0,
              child: imageWidget,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: isCircular ? TextAlign.center : TextAlign.start,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: isCircular ? TextAlign.center : TextAlign.start,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  void _showRemoveArtistSheet(BuildContext context, Artist artist, MusicLibraryProvider libraryProvider) {
    final artPic = SaavnApiService.hasCuratedArtistPic(artist.name)
        ? SaavnApiService.getCuratedArtistPic(artist.name)
        : (artist.imageUrl.isNotEmpty && !artist.imageUrl.contains('unsplash.com') ? artist.imageUrl : '');

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E1E1E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 18),
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Row(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: const Color(0xFF2C2C2C),
                      backgroundImage: artPic.isNotEmpty ? NetworkImage(artPic) : null,
                      child: artPic.isEmpty
                          ? Text(
                              artist.name.isNotEmpty ? artist.name[0].toUpperCase() : 'A',
                              style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 18),
                            )
                          : null,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            artist.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Artist • Followed',
                            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const Divider(color: Colors.white12, height: 1),
                const SizedBox(height: 10),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 26),
                  title: const Text(
                    'Remove from Library',
                    style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w600, fontSize: 15),
                  ),
                  subtitle: const Text(
                    'Unfollow this artist and remove from your collection',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    libraryProvider.removeArtist(artist.name);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Removed ${artist.name} from Library'),
                        backgroundColor: const Color(0xFF282828),
                        duration: const Duration(seconds: 2),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showDeletePlaylistSheet(BuildContext context, Playlist playlist, MusicLibraryProvider libraryProvider) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E1E1E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 18),
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: Image.network(
                        playlist.coverUrl,
                        width: 52,
                        height: 52,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          width: 52,
                          height: 52,
                          color: const Color(0xFF2C2C2C),
                          child: const Icon(Icons.queue_music, color: AppColors.primary),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            playlist.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Playlist • (${playlist.songs.length} songs)',
                            style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const Divider(color: Colors.white12, height: 1),
                const SizedBox(height: 10),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 26),
                  title: const Text(
                    'Delete Playlist',
                    style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w600, fontSize: 15),
                  ),
                  subtitle: const Text(
                    'Delete this playlist and remove all saved tracks inside',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    libraryProvider.deletePlaylist(playlist);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Deleted "${playlist.title}"'),
                        backgroundColor: const Color(0xFF282828),
                        duration: const Duration(seconds: 2),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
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
              title: const Text('Recently Added', style: TextStyle(color: Colors.white)),
              trailing: _sortBy == 'Recently Added' ? const Icon(Icons.check, color: AppColors.primary) : null,
              onTap: () {
                setState(() => _sortBy = 'Recently Added');
                Navigator.pop(ctx);
              },
            ),
            ListTile(
              title: const Text('Alphabetical (A-Z)', style: TextStyle(color: Colors.white)),
              trailing: _sortBy.contains('Alphabetical') ? const Icon(Icons.check, color: AppColors.primary) : null,
              onTap: () {
                setState(() => _sortBy = 'Alphabetical (A-Z)');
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
