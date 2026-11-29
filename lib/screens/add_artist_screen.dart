import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/artist_model.dart';
import '../providers/music_library_provider.dart';
import '../services/saavn_api_service.dart';
import '../theme/app_colors.dart';

class AddArtistScreen extends StatefulWidget {
  const AddArtistScreen({super.key});

  @override
  State<AddArtistScreen> createState() => _AddArtistScreenState();
}

class _AddArtistScreenState extends State<AddArtistScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedCategory = 'All';
  final Set<String> _selectedArtistNames = {};
  Timer? _searchDebounce;
  bool _isSearchingApi = false;
  List<Map<String, String>> _apiArtists = [];

  // Verified Catalog with Verified 500x500 JioSaavn CDN Cut-outs
  final List<Map<String, String>> _catalogArtists = [
    // Punjabi
    {'name': 'Karan Aujla', 'category': 'Punjabi', 'image': 'https://c.saavncdn.com/artists/Karan_Aujla_005_20260925061936_500x500.jpg'},
    {'name': 'Diljit Dosanjh', 'category': 'Punjabi', 'image': 'https://c.saavncdn.com/artists/Diljit_Dosanjh_005_20231025073054_500x500.jpg'},
    {'name': 'Sidhu Moose Wala', 'category': 'Punjabi', 'image': 'https://c.saavncdn.com/artists/Sidhu_Moose_Wala_004_20250617183705_500x500.jpg'},
    {'name': 'Cheema Y', 'category': 'Punjabi', 'image': 'https://c.saavncdn.com/647/ANYWAY-Punjabi-2023-20260507164257-500x500.jpg'},
    {'name': 'Shubh', 'category': 'Punjabi', 'image': 'https://c.saavncdn.com/artists/Shubh_000_20220921112507_500x500.jpg'},
    {'name': 'AP Dhillon', 'category': 'Punjabi', 'image': 'https://c.saavncdn.com/artists/AP_Dhillon_003_20230818113429_500x500.jpg'},
    {'name': 'Gur Sidhu', 'category': 'Punjabi', 'image': 'https://c.saavncdn.com/artists/Gur_Sidhu_002_20220617065912_500x500.jpg'},
    {'name': 'Arjan Dhillon', 'category': 'Punjabi', 'image': 'https://c.saavncdn.com/artists/Arjan_Dhillon_003_20231120090848_500x500.jpg'},
    {'name': 'Jordan Sandhu', 'category': 'Punjabi', 'image': 'https://c.saavncdn.com/artists/Jordan_Sandhu_004_20220617065955_500x500.jpg'},
    {'name': 'Prem Dhillon', 'category': 'Punjabi', 'image': 'https://c.saavncdn.com/artists/Prem_Dhillon_003_20220617070012_500x500.jpg'},
    {'name': 'Amrinder Gill', 'category': 'Punjabi', 'image': 'https://c.saavncdn.com/artists/Amrinder_Gill_003_20210924082827_500x500.jpg'},
    {'name': 'Amrit Maan', 'category': 'Punjabi', 'image': 'https://c.saavncdn.com/artists/Amrit_Maan_003_20220317070337_500x500.jpg'},
    {'name': 'Guru Randhawa', 'category': 'Punjabi', 'image': 'https://c.saavncdn.com/artists/Guru_Randhawa_005_20261026140443_500x500.jpg'},
    {'name': 'B Praak', 'category': 'Punjabi', 'image': 'https://c.saavncdn.com/artists/B_Praak_004_20210709082725_500x500.jpg'},
    {'name': 'Jass Manak', 'category': 'Punjabi', 'image': 'https://c.saavncdn.com/artists/Jass_Manak_001_20240119064204_500x500.jpg'},
    {'name': 'Sunanda Sharma', 'category': 'Punjabi', 'image': 'https://c.saavncdn.com/545/Jaani-Tera-Naa-Punjabi-2017-500x500.jpg'},
    {'name': 'Yo Yo Honey Singh', 'category': 'Punjabi', 'image': 'https://c.saavncdn.com/artists/Yo_Yo_Honey_Singh_004_20260811095253_500x500.jpg'},
    // Hindi
    {'name': 'Arijit Singh', 'category': 'Hindi', 'image': 'https://c.saavncdn.com/artists/Arijit_Singh_004_20241118063717_500x500.jpg'},
    {'name': 'Shreya Ghoshal', 'category': 'Hindi', 'image': 'https://c.saavncdn.com/artists/Shreya_Ghoshal_007_20241101074144_500x500.jpg'},
    {'name': 'Atif Aslam', 'category': 'Hindi', 'image': 'https://c.saavncdn.com/artists/Atif_Aslam_004_20220324103822_500x500.jpg'},
    {'name': 'Jubin Nautiyal', 'category': 'Hindi', 'image': 'https://c.saavncdn.com/artists/Jubin_Nautiyal_004_20241118063737_500x500.jpg'},
    {'name': 'Sonu Nigam', 'category': 'Hindi', 'image': 'https://c.saavncdn.com/artists/Sonu_Nigam_003_20200227072443_500x500.jpg'},
    {'name': 'Badshah', 'category': 'Hindi', 'image': 'https://c.saavncdn.com/artists/Badshah_006_20241118064015_500x500.jpg'},
    {'name': 'Darshan Raval', 'category': 'Hindi', 'image': 'https://c.saavncdn.com/artists/Darshan_Raval_004_20230713063544_500x500.jpg'},
    // International / English
    {'name': 'The Weeknd', 'category': 'International', 'image': 'https://c.saavncdn.com/artists/The_Weeknd_002_20241003071400_500x500.jpg'},
    {'name': 'Taylor Swift', 'category': 'International', 'image': 'https://c.saavncdn.com/artists/Taylor_Swift_003_20200226074119_500x500.jpg'},
    {'name': 'Drake', 'category': 'International', 'image': 'https://c.saavncdn.com/artists/Drake_006_20260520062317_500x500.jpg'},
    {'name': 'Ed Sheeran', 'category': 'International', 'image': 'https://c.saavncdn.com/artists/Ed_Sheeran_002_20250625073038_500x500.jpg'},
    {'name': 'Justin Bieber', 'category': 'International', 'image': 'https://c.saavncdn.com/artists/Justin_Bieber_005_20201127112218_500x500.jpg'},
    {'name': 'Dua Lipa', 'category': 'International', 'image': 'https://c.saavncdn.com/artists/Dua_Lipa_004_20231120090922_500x500.jpg'},
    {'name': 'Eminem', 'category': 'International', 'image': 'https://c.saavncdn.com/artists/Eminem_002_20200227074903_500x500.jpg'},
    {'name': 'Billie Eilish', 'category': 'International', 'image': 'https://c.saavncdn.com/artists/Billie_Eilish_003_20200227074812_500x500.jpg'},
    {'name': 'Post Malone', 'category': 'International', 'image': 'https://c.saavncdn.com/artists/Post_Malone_002_20200227075142_500x500.jpg'},
  ];

  @override
  void dispose() {
    _searchController.dispose();
    _searchDebounce?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String text) {
    _searchDebounce?.cancel();
    final query = text.trim();
    if (query.isEmpty) {
      setState(() {
        _isSearchingApi = false;
        _apiArtists = [];
      });
      return;
    }

    _searchDebounce = Timer(const Duration(milliseconds: 400), () async {
      setState(() => _isSearchingApi = true);
      try {
        final songs = await SaavnApiService.searchSongs(query);
        final Set<String> seen = {};
        final List<Map<String, String>> results = [];

        for (final song in songs) {
          final artName = song.artist.split(',').first.trim();
          if (artName.isNotEmpty && !seen.contains(artName.toLowerCase())) {
            seen.add(artName.toLowerCase());
            results.add({
              'name': artName,
              'category': song.language.isNotEmpty ? song.language : 'Music',
              'image': song.coverUrl,
            });
          }
        }

        if (mounted) {
          setState(() {
            _apiArtists = results;
            _isSearchingApi = false;
          });
        }
      } catch (_) {
        if (mounted) setState(() => _isSearchingApi = false);
      }
    });
  }

  List<Map<String, String>> _getFilteredArtists() {
    final query = _searchController.text.trim().toLowerCase();

    if (_apiArtists.isNotEmpty) {
      return _apiArtists;
    }

    return _catalogArtists.where((a) {
      final matchesQuery = query.isEmpty || a['name']!.toLowerCase().contains(query);
      final matchesCat = _selectedCategory == 'All' || a['category']!.toLowerCase() == _selectedCategory.toLowerCase();
      return matchesQuery && matchesCat;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final libraryProvider = Provider.of<MusicLibraryProvider>(context);
    final displayedArtists = _getFilteredArtists();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: const Color(0xFF181818),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Add Artists to Library',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18),
        ),
        actions: [
          if (_selectedArtistNames.isNotEmpty)
            TextButton(
              onPressed: () => _saveAndReturn(libraryProvider),
              child: Text(
                'Add (${_selectedArtistNames.length})',
                style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 15),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Search Bar
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Container(
                height: 46,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: TextField(
                  controller: _searchController,
                  onChanged: _onSearchChanged,
                  style: const TextStyle(color: Colors.black, fontSize: 15),
                  decoration: InputDecoration(
                    hintText: 'Search any artist (e.g. Karan Aujla, Drake)...',
                    hintStyle: const TextStyle(color: Colors.black54, fontSize: 14),
                    prefixIcon: const Icon(Icons.search, color: Colors.black87),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, color: Colors.black54),
                            onPressed: () {
                              _searchController.clear();
                              _onSearchChanged('');
                            },
                          )
                        : null,
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ),

            // Category Chips (Punjabi, Hindi, International, All)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Row(
                  children: [
                    _buildCategoryChip('All'),
                    const SizedBox(width: 8),
                    _buildCategoryChip('Punjabi'),
                    const SizedBox(width: 8),
                    _buildCategoryChip('Hindi'),
                    const SizedBox(width: 8),
                    _buildCategoryChip('International'),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 8),

            // Artists Grid
            Expanded(
              child: _isSearchingApi
                  ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                  : displayedArtists.isEmpty
                      ? const Center(
                          child: Text(
                            'No artists found.\nTry typing a different name in search!',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.white54, fontSize: 14),
                          ),
                        )
                      : GridView.builder(
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 10, 16, 100),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            childAspectRatio: 0.82,
                            crossAxisSpacing: 14,
                            mainAxisSpacing: 16,
                          ),
                          itemCount: displayedArtists.length,
                          itemBuilder: (context, index) {
                            final artistMap = displayedArtists[index];
                            final name = artistMap['name']!;
                            final img = artistMap['image'] ?? '';
                            final isAlreadyInLibrary = libraryProvider.isFollowingArtist(name);
                            final isSelected = _selectedArtistNames.contains(name);

                            return GestureDetector(
                              onTap: () {
                                if (isAlreadyInLibrary) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('$name is already in your library!')),
                                  );
                                  return;
                                }
                                setState(() {
                                  if (isSelected) {
                                    _selectedArtistNames.remove(name);
                                  } else {
                                    _selectedArtistNames.add(name);
                                  }
                                });
                              },
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Stack(
                                    children: [
                                      CircleAvatar(
                                        radius: 46,
                                        backgroundColor: const Color(0xFF282828),
                                        backgroundImage: (img.isNotEmpty && img.startsWith('http'))
                                            ? NetworkImage(img)
                                            : null,
                                        child: (img.isEmpty || !img.startsWith('http'))
                                            ? Text(
                                                name.isNotEmpty ? name[0].toUpperCase() : '?',
                                                style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
                                              )
                                            : null,
                                      ),
                                      if (isSelected || isAlreadyInLibrary)
                                        Positioned.fill(
                                          child: Container(
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: (isSelected ? AppColors.primary : Colors.black).withOpacity(0.55),
                                            ),
                                            child: Icon(
                                              isAlreadyInLibrary ? Icons.check_circle : Icons.check,
                                              color: Colors.white,
                                              size: 34,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: isSelected ? AppColors.primary : Colors.white,
                                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                                      fontSize: 13,
                                    ),
                                  ),
                                  Text(
                                    isAlreadyInLibrary ? 'Added' : (artistMap['category'] ?? 'Artist'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: isAlreadyInLibrary ? AppColors.primary : Colors.white38,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _selectedArtistNames.isNotEmpty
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
                    onPressed: () => _saveAndReturn(libraryProvider),
                    child: Text(
                      'Add ${_selectedArtistNames.length} Artist${_selectedArtistNames.length > 1 ? 's' : ''} to Library',
                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
                    ),
                  ),
                ),
              ),
            )
          : null,
    );
  }

  Widget _buildCategoryChip(String category) {
    final isSelected = _selectedCategory == category;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedCategory = category;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : const Color(0xFF282828),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          category,
          style: TextStyle(
            color: isSelected ? Colors.black : Colors.white,
            fontWeight: isSelected ? FontWeight.w900 : FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  void _saveAndReturn(MusicLibraryProvider lib) {
    if (_selectedArtistNames.isEmpty) return;

    for (final name in _selectedArtistNames) {
      // Find matching map
      final match = _catalogArtists.firstWhere(
        (a) => a['name']!.toLowerCase() == name.toLowerCase(),
        orElse: () => _apiArtists.firstWhere(
          (a) => a['name']!.toLowerCase() == name.toLowerCase(),
          orElse: () => {'name': name, 'image': '', 'category': 'Music'},
        ),
      );

      final artist = Artist(
        id: 'user_art_${DateTime.now().millisecondsSinceEpoch}_${name.hashCode}',
        name: match['name']!,
        imageUrl: match['image'] ?? '',
        bio: 'Artist followed in your library.',
        language: match['category'] ?? 'Hindi',
        genre: match['category'] ?? 'Pop',
      );

      lib.addArtist(artist);
    }

    final count = _selectedArtistNames.length;
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Added $count artist${count > 1 ? 's' : ''} to your library!')),
    );
  }
}
