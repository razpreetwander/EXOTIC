import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/playlist_model.dart';
import '../models/song_model.dart';
import '../providers/music_library_provider.dart';
import '../services/saavn_api_service.dart';
import '../theme/app_colors.dart';

class CreatePlaylistScreen extends StatefulWidget {
  const CreatePlaylistScreen({super.key});

  @override
  State<CreatePlaylistScreen> createState() => _CreatePlaylistScreenState();
}

class _CreatePlaylistScreenState extends State<CreatePlaylistScreen> {
  final TextEditingController _titleController = TextEditingController(text: 'My Playlist');
  final TextEditingController _descController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();

  final List<Song> _selectedSongs = [];
  List<Song> _searchResults = [];
  bool _isSearching = false;
  Timer? _searchDebounce;

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _searchController.dispose();
    _searchDebounce?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    _searchDebounce?.cancel();
    final q = query.trim();
    if (q.isEmpty) {
      setState(() {
        _isSearching = false;
        _searchResults = [];
      });
      return;
    }

    _searchDebounce = Timer(const Duration(milliseconds: 350), () async {
      setState(() => _isSearching = true);
      try {
        final songs = await SaavnApiService.searchSongs(q);
        if (mounted) {
          setState(() {
            _searchResults = songs;
            _isSearching = false;
          });
        }
      } catch (_) {
        if (mounted) setState(() => _isSearching = false);
      }
    });
  }

  void _toggleSong(Song song) {
    setState(() {
      final idx = _selectedSongs.indexWhere((s) => s.id == song.id);
      if (idx != -1) {
        _selectedSongs.removeAt(idx);
      } else {
        _selectedSongs.add(song);
      }
    });
  }

  bool _isSongSelected(Song song) {
    return _selectedSongs.any((s) => s.id == song.id);
  }

  void _createAndSave(MusicLibraryProvider lib) {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a playlist name!')),
      );
      return;
    }

    final newPlaylist = Playlist(
      id: 'custom_pl_${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      description: _descController.text.trim(),
      coverUrl: _selectedSongs.isNotEmpty
          ? _selectedSongs.first.coverUrl
          : 'https://images.unsplash.com/photo-1514525253161-7a46d19cd819?q=80&w=800',
      songs: List.from(_selectedSongs),
    );

    lib.createPlaylistWithSongs(newPlaylist);
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Created "$title" with ${_selectedSongs.length} songs!')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final libraryProvider = Provider.of<MusicLibraryProvider>(context);
    final likedSongs = libraryProvider.likedSongs;
    final isQueryEmpty = _searchController.text.trim().isEmpty;
    final displayedPool = isQueryEmpty ? likedSongs : _searchResults;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: const Color(0xFF181818),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'New Playlist',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              ),
              onPressed: () => _createAndSave(libraryProvider),
              child: const Text('Save', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Playlist Metadata Header (Cover + Title + Description)
            Container(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              color: const Color(0xFF161616),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Playlist Cover Thumbnail
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      width: 72,
                      height: 72,
                      color: const Color(0xFF242424),
                      child: _selectedSongs.isNotEmpty && _selectedSongs.first.coverUrl.isNotEmpty
                          ? Image.network(
                              _selectedSongs.first.coverUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const Icon(Icons.queue_music, color: AppColors.primary, size: 36),
                            )
                          : const Icon(Icons.queue_music, color: AppColors.primary, size: 36),
                    ),
                  ),
                  const SizedBox(width: 14),

                  // Title & Description Inputs
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextField(
                          controller: _titleController,
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                          decoration: const InputDecoration(
                            hintText: 'Playlist Name',
                            hintStyle: TextStyle(color: Colors.white38),
                            isDense: true,
                            contentPadding: EdgeInsets.zero,
                            border: InputBorder.none,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _descController,
                          style: const TextStyle(color: Colors.white70, fontSize: 13),
                          decoration: const InputDecoration(
                            hintText: 'Add an optional description...',
                            hintStyle: TextStyle(color: Colors.white30, fontSize: 13),
                            isDense: true,
                            contentPadding: EdgeInsets.zero,
                            border: InputBorder.none,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${_selectedSongs.length} song${_selectedSongs.length == 1 ? '' : 's'} added',
                          style: const TextStyle(color: AppColors.primary, fontSize: 11, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const Divider(color: Colors.white10, height: 1),

            // Search Bar to Add Songs
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Container(
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: TextField(
                  controller: _searchController,
                  onChanged: _onSearchChanged,
                  style: const TextStyle(color: Colors.black, fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'Search songs to add...',
                    hintStyle: const TextStyle(color: Colors.black54, fontSize: 14),
                    prefixIcon: const Icon(Icons.search, color: Colors.black87, size: 22),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, color: Colors.black54, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              _onSearchChanged('');
                            },
                          )
                        : null,
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
            ),

            // Section Label
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
              child: Text(
                isQueryEmpty ? 'From Your Liked Songs (${likedSongs.length})' : 'Search Results',
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 13, fontWeight: FontWeight.bold),
              ),
            ),

            // Songs List
            Expanded(
              child: _isSearching
                  ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                  : displayedPool.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              isQueryEmpty
                                  ? 'No liked songs yet.\nType in search bar above to find and add songs!'
                                  : 'No songs found for "${_searchController.text}".',
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.white54, fontSize: 13),
                            ),
                          ),
                        )
                      : ListView.builder(
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.only(bottom: 90),
                          itemCount: displayedPool.length,
                          itemBuilder: (context, index) {
                            final song = displayedPool[index];
                            final isSel = _isSongSelected(song);

                            return ListTile(
                              leading: ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: Image.network(
                                  song.coverUrl,
                                  width: 46,
                                  height: 46,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => Container(
                                    width: 46,
                                    height: 46,
                                    color: const Color(0xFF282828),
                                    child: const Icon(Icons.music_note, color: Colors.white54),
                                  ),
                                ),
                              ),
                              title: Text(
                                song.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: isSel ? AppColors.primary : Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                              subtitle: Text(
                                song.artist,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                              ),
                              trailing: IconButton(
                                icon: Icon(
                                  isSel ? Icons.check_circle : Icons.add_circle_outline,
                                  color: isSel ? AppColors.primary : Colors.white60,
                                  size: 26,
                                ),
                                onPressed: () => _toggleSong(song),
                              ),
                              onTap: () => _toggleSong(song),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _selectedSongs.isNotEmpty
          ? Container(
              padding: const EdgeInsets.all(16),
              color: const Color(0xFF181818),
              child: SafeArea(
                child: SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.black,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                    ),
                    onPressed: () => _createAndSave(libraryProvider),
                    child: Text(
                      'Create Playlist with ${_selectedSongs.length} Song${_selectedSongs.length > 1 ? 's' : ''}',
                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
                    ),
                  ),
                ),
              ),
            )
          : null,
    );
  }
}
