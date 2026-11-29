import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/music_data.dart';
import '../models/song_model.dart';
import '../models/artist_model.dart';
import '../providers/audio_player_provider.dart';
import '../providers/music_library_provider.dart';
import '../services/saavn_api_service.dart';
import '../theme/app_colors.dart';
import 'artist_profile_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounceTimer;

  bool _isLoading = false;
  List<Song> _searchResults = [];
  List<Artist> _artistResults = [];

  List<String> _recentSearches = [];
  List<String> _favoriteArtists = [];

  static const String _prefRecentSearchesKey = 'user_recent_searches_list';

  @override
  void initState() {
    super.initState();
    _loadRecentSearchesAndTaste();
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadRecentSearchesAndTaste() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final recents = prefs.getStringList(_prefRecentSearchesKey) ?? [];
      final preferredArtists = prefs.getStringList('user_preferred_artists') ?? [];

      if (mounted) {
        setState(() {
          _recentSearches = recents;
          _favoriteArtists = preferredArtists;
        });
      }
    } catch (e) {
      debugPrint('Error loading search history: $e');
    }
  }

  Future<void> _saveRecentSearch(String query) async {
    final clean = query.trim();
    if (clean.isEmpty) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      _recentSearches.removeWhere((item) => item.toLowerCase() == clean.toLowerCase());
      _recentSearches.insert(0, clean);
      if (_recentSearches.length > 15) {
        _recentSearches = _recentSearches.sublist(0, 15);
      }
      await prefs.setStringList(_prefRecentSearchesKey, _recentSearches);
      if (mounted) setState(() {});
    } catch (e) {
      debugPrint('Error saving search history: $e');
    }
  }

  Future<void> _removeRecentSearch(String query) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      setState(() {
        _recentSearches.remove(query);
      });
      await prefs.setStringList(_prefRecentSearchesKey, _recentSearches);
    } catch (e) {
      debugPrint('Error removing search item: $e');
    }
  }

  Future<void> _clearAllRecentSearches() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      setState(() {
        _recentSearches.clear();
      });
      await prefs.remove(_prefRecentSearchesKey);
    } catch (e) {
      debugPrint('Error clearing search history: $e');
    }
  }

  void _onSearchChanged(String query) {
    _debounceTimer?.cancel();
    if (query.trim().isEmpty) {
      setState(() {
        _isLoading = false;
        _searchResults = [];
        _artistResults = [];
      });
      return;
    }

    _debounceTimer = Timer(const Duration(milliseconds: 380), () {
      _performSearch(query.trim());
    });
  }

  Future<void> _performSearch(String query) async {
    final cleanQuery = query.trim();
    if (cleanQuery.isEmpty) return;

    _saveRecentSearch(cleanQuery);
    setState(() => _isLoading = true);

    try {
      // Direct Song and Artist search from JioSaavn API (100% playable HD streams)
      final saavnSongsFuture = SaavnApiService.searchSongs(cleanQuery, limit: 30);
      final saavnArtistsFuture = SaavnApiService.searchArtists(cleanQuery, limit: 8);

      final saavnSongs = await saavnSongsFuture;
      final saavnArtists = await saavnArtistsFuture;

      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _searchResults = saavnSongs;
        _artistResults = saavnArtists;
      });
    } catch (e) {
      debugPrint('Error during API music search: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// Browse by language: fetch 10 random songs and 2-3 random artists
  Future<void> _browseLanguage(String language) async {
    _searchController.text = language;
    _saveRecentSearch(language);
    setState(() {
      _isLoading = true;
      _searchResults = [];
      _artistResults = [];
    });

    try {
      final allSongs = await SaavnApiService.searchSongs('$language hits', limit: 40);
      allSongs.shuffle();
      final randomSongs = allSongs.take(15).toList();

      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _searchResults = randomSongs;
        _artistResults = []; // Keep empty so no broken or mismatched artist cards appear
      });
    } catch (e) {
      debugPrint('Error browsing language $language: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final libraryProvider = Provider.of<MusicLibraryProvider>(context);
    final playerProvider = Provider.of<AudioPlayerProvider>(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 16),
              const Text(
                'Search',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 14),

              // Search Bar
              TextField(
                controller: _searchController,
                onChanged: _onSearchChanged,
                onSubmitted: _performSearch,
                style: const TextStyle(color: AppColors.textPrimary),
                decoration: InputDecoration(
                  hintText: 'Songs, artists, or podcasts...',
                  hintStyle: const TextStyle(color: AppColors.textSecondary),
                  prefixIcon: const Icon(Icons.search, color: AppColors.primary),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, color: AppColors.textMuted),
                          onPressed: () {
                            _searchController.clear();
                            _onSearchChanged('');
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: AppColors.surfaceLight,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Content Area
              Expanded(
                child: _isLoading
                    ? const Center(
                        child: CircularProgressIndicator(
                          valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                        ),
                      )
                    : _searchController.text.trim().isNotEmpty || _searchResults.isNotEmpty
                        ? _buildSearchResultsList(_searchResults, playerProvider, libraryProvider)
                        : _buildRecentAndFavoritesView(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRecentAndFavoritesView() {
    return ListView(
      physics: const BouncingScrollPhysics(),
      children: [
        // 1. RECENT SEARCHES
        if (_recentSearches.isNotEmpty) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Recent searches',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              TextButton(
                onPressed: _clearAllRecentSearches,
                child: const Text('Clear all', style: TextStyle(color: AppColors.primary, fontSize: 13, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ..._recentSearches.take(8).map((query) {
            return ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.history, color: AppColors.textSecondary, size: 20),
              title: Text(
                query,
                style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500),
              ),
              trailing: IconButton(
                icon: const Icon(Icons.close, color: Colors.white38, size: 18),
                onPressed: () => _removeRecentSearch(query),
              ),
              onTap: () {
                _searchController.text = query;
                _performSearch(query);
              },
            );
          }),
          const SizedBox(height: 20),
        ],

        // 2. YOUR FAVORITES
        if (_favoriteArtists.isNotEmpty) ...[
          const Text(
            'Your favorites',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _favoriteArtists.map((artistName) {
              return ActionChip(
                backgroundColor: const Color(0xFF22242B),
                side: const BorderSide(color: Colors.white12),
                avatar: const Icon(Icons.favorite, color: AppColors.primary, size: 15),
                label: Text(artistName, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
                onPressed: () {
                  _searchController.text = artistName;
                  _performSearch(artistName);
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 24),
        ],

        // 3. BROWSE BY LANGUAGE GRID
        const Text(
          'Browse languages',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            childAspectRatio: 1.6,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
          ),
          itemCount: MusicData.languages.length,
          itemBuilder: (context, index) {
            final item = MusicData.languages[index];
            final String name = item['name']!;
            final Color color = Color(int.parse(item['color']!));

            return GestureDetector(
              onTap: () => _browseLanguage(name),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Stack(
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Positioned(
                      right: -10,
                      bottom: -10,
                      child: Transform.rotate(
                        angle: 0.3,
                        child: Container(
                          width: 50,
                          height: 50,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Icon(Icons.music_note, color: Colors.white, size: 30),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 120),
      ],
    );
  }

  Widget _buildSearchResultsList(
    List<Song> results,
    AudioPlayerProvider playerProvider,
    MusicLibraryProvider libraryProvider,
  ) {
    if (results.isEmpty && _artistResults.isEmpty) {
      return const Center(
        child: Text(
          'No tracks or artists found. Try another query.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
      );
    }

    return ListView(
      physics: const BouncingScrollPhysics(),
      children: [
        // 1. FEATURED ARTISTS SECTION (2-3 random/matching artists)
        if (_artistResults.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 12),
            child: Row(
              children: [
                const Text(
                  'Artists',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.18),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${_artistResults.length}',
                    style: const TextStyle(color: AppColors.primary, fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 128,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: _artistResults.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, idx) {
                final artist = _artistResults[idx];
                return GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ArtistProfileScreen(artist: artist),
                      ),
                    );
                  },
                  child: Container(
                    width: 110,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E1E1E),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Builder(
                          builder: (context) {
                            final artPic = SaavnApiService.hasCuratedArtistPic(artist.name)
                                ? SaavnApiService.getCuratedArtistPic(artist.name)
                                : (artist.imageUrl.isNotEmpty && !artist.imageUrl.contains('unsplash.com') ? artist.imageUrl : '');
                            return CircleAvatar(
                              radius: 28,
                              backgroundColor: AppColors.surfaceLight,
                              backgroundImage: artPic.isNotEmpty
                                  ? NetworkImage(artPic)
                                  : null,
                              child: artPic.isEmpty
                                  ? Text(
                                      artist.name.isNotEmpty ? artist.name[0].toUpperCase() : 'A',
                                      style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 18),
                                    )
                                  : null,
                            );
                          },
                        ),
                        const SizedBox(height: 8),
                        Text(
                          artist.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Artist',
                          style: TextStyle(color: AppColors.textSecondary, fontSize: 10),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 18),
        ],

        // 2. SONGS SECTION (e.g. 10 songs)
        if (results.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                const Text(
                  'Songs',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.white10,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${results.length}',
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
          ...results.map((song) {
            final isCurrent = playerProvider.currentSong?.id == song.id;

            return ListTile(
              contentPadding: const EdgeInsets.symmetric(vertical: 4),
              leading: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: Image.network(
                  song.coverUrl,
                  width: 50,
                  height: 50,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    width: 50,
                    height: 50,
                    color: AppColors.surfaceLight,
                    child: const Icon(Icons.music_note, color: AppColors.textMuted),
                  ),
                ),
              ),
              title: Text(
                song.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: isCurrent ? AppColors.primary : AppColors.textPrimary,
                  fontWeight: isCurrent ? FontWeight.bold : FontWeight.w600,
                ),
              ),
              subtitle: Text(
                '${song.artist} • ${song.album}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
              trailing: IconButton(
                icon: Icon(
                  libraryProvider.isLiked(song.id) ? Icons.favorite : Icons.favorite_border,
                  color: libraryProvider.isLiked(song.id) ? AppColors.primary : AppColors.textMuted,
                  size: 20,
                ),
                onPressed: () {
                  libraryProvider.toggleLikeSong(song);
                },
              ),
              onTap: () {
                libraryProvider.logRecentlyPlayed(song);
                playerProvider.playSong(song, contextPlaylist: results);
              },
            );
          }),
        ],
        const SizedBox(height: 120),
      ],
    );
  }
}
