import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/artist_model.dart';
import '../models/song_model.dart';
import '../models/playlist_model.dart';
import '../models/album_model.dart';
import '../providers/audio_player_provider.dart';
import '../providers/music_library_provider.dart';
import '../providers/admin_provider.dart';
import '../providers/settings_provider.dart';
import '../services/saavn_api_service.dart';
import '../services/local_music_service.dart';
import '../services/notification_service.dart';
import '../theme/app_colors.dart';
import '../widgets/app_drawer.dart';
import 'artist_profile_screen.dart';
import 'playlist_detail_screen.dart';
import '../widgets/playback_mode_sheet.dart';

class QuickPickEntry {
  final String title;
  final String? subtitle;
  final String imageUrl;
  final bool isArtist;
  final bool isAlbum;
  final Song? song;
  final Artist? artist;
  final Map<String, dynamic>? album;

  QuickPickEntry({
    required this.title,
    this.subtitle,
    required this.imageUrl,
    this.isArtist = false,
    this.isAlbum = false,
    this.song,
    this.artist,
    this.album,
  });
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _selectedFilter = 'All'; // 'All', 'Music', 'Local', 'Favorite', 'Playlist'
  String? _selectedPlaylistId;
  List<Song> _localSongs = [];
  bool _isLoadingLocal = false;
  String _musicSubFilter = 'All'; // 'All', 'Music', 'Following', 'Podcasts'
  bool _isLoadingTab = false;

  // 12 Requested Dynamic Home Feed Sections (Strict User Sequence)
  List<QuickPickEntry> _quickPickItems = []; // 10 Diverse Quick Picks (Liked, Recents, Artists, 1 Artist tile, 1 Album tile)
  List<Song> _saavnQuickPicks = [];         // 1. QUICK PICKS FOR YOU (songs list for playback context)
  List<Artist> _userFavoriteArtists = [];   // 2. Your favourite artists
  List<Song> _recommendedForYou = [];       // 3. Recommended for you
  List<Song> _featuredReleases = [];        // 4. Featured Releases
  List<Song> _recentFallback = [];          // 5. RECENT (fallback if history empty)
  List<Map<String, dynamic>> _albumsYouLike = []; // 6. Albums you like
  List<Map<String, dynamic>> _followedArtistsAlbums = []; // Followed artists latest releases
  List<Song> _recommendedToday = [];        // 7. Recommended for today
  List<Song> _toGetYouStarted = [];         // 8. To get you started
  List<Artist> _suggestedArtists = [];      // 9. suggested artists
  List<Song> _basedOnLatest = [];           // 10. based on your latest listening
  List<Song> _trendingSongs = [];           // 11. trending
  List<Song> _popularSongs = [];            // 12. popular

  bool _isFetchingSaavn = false;
  String _lang1Name = 'Hindi';
  String _lang2Name = 'Punjabi';
  String _primaryArtistName = 'Artist';
  String _secondaryArtistName = 'Artist';

  @override
  void initState() {
    super.initState();
    _fetchJioSaavnHomeFeed();
  }

  bool _isSongForLanguage(Song song, String targetLang) {
    final lang = song.language.toLowerCase().trim();
    final target = targetLang.toLowerCase().trim();

    if (target == 'english' || target == 'international') {
      const indianLangs = {
        'hindi', 'punjabi', 'tamil', 'telugu', 'bhojpuri', 'haryanvi',
        'bengali', 'marathi', 'gujarati', 'malayalam', 'kannada',
        'rajasthani', 'urdu', 'odia', 'assamese'
      };
      if (indianLangs.contains(lang)) {
        return false;
      }
      return lang == 'english' || lang == 'instrumental' || lang.isEmpty;
    }

    if (target == 'punjabi') {
      return lang == 'punjabi';
    }

    if (target == 'hindi') {
      return lang == 'hindi';
    }

    if (target == 'haryanvi') {
      return lang == 'haryanvi';
    }

    if (target == 'bhojpuri') {
      return lang == 'bhojpuri';
    }

    return lang == target || lang.isEmpty;
  }

  Future<void> _fetchJioSaavnHomeFeed() async {
    if (_isFetchingSaavn) return;
    setState(() => _isFetchingSaavn = true);

    try {
      final library = Provider.of<MusicLibraryProvider>(context, listen: false);
      final prefs = await SharedPreferences.getInstance();
      final preferredArtists = prefs.getStringList('user_preferred_artists') ?? [];
      final preferredLanguages = prefs.getStringList('user_preferred_languages') ?? [];

      // Determine active target language cleanly
      String activeLanguage = 'English';
      if (preferredLanguages.isNotEmpty) {
        final firstLang = preferredLanguages.first.trim();
        if (firstLang.toLowerCase() == 'international' || firstLang.toLowerCase() == 'english') {
          activeLanguage = 'English';
        } else if (firstLang.toLowerCase() == 'punjabi') {
          activeLanguage = 'Punjabi';
        } else if (firstLang.toLowerCase() == 'hindi') {
          activeLanguage = 'Hindi';
        } else {
          activeLanguage = firstLang;
        }
      } else if (preferredArtists.any((a) => ['Karan Aujla', 'Diljit Dosanjh', 'Sidhu Moose Wala', 'Shubh', 'AP Dhillon'].contains(a))) {
        activeLanguage = 'Punjabi';
      } else if (preferredArtists.any((a) => ['Arijit Singh', 'Shreya Ghoshal', 'Atif Aslam', 'Jubin Nautiyal'].contains(a))) {
        activeLanguage = 'Hindi';
      }

      // Verified Artist Catalog by Language
      final Map<String, List<Map<String, String>>> verifiedArtistsByLanguage = {
        'English': [
          {'name': 'The Weeknd', 'image': 'https://c.saavncdn.com/artists/The_Weeknd_002_20241003071400_500x500.jpg'},
          {'name': 'Taylor Swift', 'image': 'https://c.saavncdn.com/artists/Taylor_Swift_003_20200226074119_500x500.jpg'},
          {'name': 'Drake', 'image': 'https://c.saavncdn.com/artists/Drake_006_20260520062317_500x500.jpg'},
          {'name': 'Dua Lipa', 'image': 'https://c.saavncdn.com/artists/Dua_Lipa_004_20231120090922_500x500.jpg'},
          {'name': 'Ed Sheeran', 'image': 'https://c.saavncdn.com/artists/Ed_Sheeran_002_20250625073038_500x500.jpg'},
          {'name': 'Justin Bieber', 'image': 'https://c.saavncdn.com/artists/Justin_Bieber_005_20201127112218_500x500.jpg'},
          {'name': 'Ariana Grande', 'image': 'https://c.saavncdn.com/artists/Ariana_Grande_007_20260616180049_500x500.jpg'},
          {'name': 'Bruno Mars', 'image': 'https://c.saavncdn.com/artists/Bruno_Mars_003_20260324060413_500x500.jpg'},
          {'name': 'Billie Eilish', 'image': 'https://c.saavncdn.com/artists/Billie_Eilish_20190211151539_500x500.jpg'},
          {'name': 'Post Malone', 'image': 'https://c.saavncdn.com/artists/Post_Malone_004_20190911070147_500x500.jpg'},
          {'name': 'Coldplay', 'image': 'https://c.saavncdn.com/artists/Coldplay_002_20241003070447_500x500.jpg'},
          {'name': 'Eminem', 'image': 'https://c.saavncdn.com/artists/Eminem_003_20240403152835_500x500.jpg'},
          {'name': 'Imagine Dragons', 'image': 'https://c.saavncdn.com/artists/Imagine_Dragons_002_20200227074955_500x500.jpg'},
        ],
        'Punjabi': [
          {'name': 'Karan Aujla', 'image': 'https://c.saavncdn.com/artists/Karan_Aujla_005_20260925061936_500x500.jpg'},
          {'name': 'Diljit Dosanjh', 'image': 'https://c.saavncdn.com/artists/Diljit_Dosanjh_005_20231025073054_500x500.jpg'},
          {'name': 'Sidhu Moose Wala', 'image': 'https://c.saavncdn.com/artists/Sidhu_Moose_Wala_004_20250617183705_500x500.jpg'},
          {'name': 'Shubh', 'image': 'https://c.saavncdn.com/artists/Shubh_000_20220921112507_500x500.jpg'},
          {'name': 'AP Dhillon', 'image': 'https://c.saavncdn.com/artists/AP_Dhillon_004_20251023102150_500x500.jpg'},
          {'name': 'Amrit Maan', 'image': 'https://c.saavncdn.com/artists/Amrit_Maan_004_20260925063200_500x500.jpg'},
          {'name': 'B Praak', 'image': 'https://c.saavncdn.com/artists/B_Praak_001_20191118112005_500x500.jpg'},
          {'name': 'Jassie Gill', 'image': 'https://c.saavncdn.com/artists/Jassie_Gill_007_20240124121355_500x500.jpg'},
          {'name': 'Amrinder Gill', 'image': 'https://c.saavncdn.com/artists/Amrinder_Gill_500x500.jpg'},
        ],
        'Hindi': [
          {'name': 'Arijit Singh', 'image': 'https://c.saavncdn.com/artists/Arijit_Singh_004_20241118063717_500x500.jpg'},
          {'name': 'Shreya Ghoshal', 'image': 'https://c.saavncdn.com/artists/Shreya_Ghoshal_007_20241101074144_500x500.jpg'},
          {'name': 'Atif Aslam', 'image': 'https://c.saavncdn.com/169/Monsoon-Bollywood-Hits-Hindi-2023-20230616161232-500x500.jpg'},
          {'name': 'Jubin Nautiyal', 'image': 'https://c.saavncdn.com/artists/Jubin_Nautiyal_003_20231130204020_500x500.jpg'},
          {'name': 'Sonu Nigam', 'image': 'https://c.saavncdn.com/artists/Sonu_Nigam_003_20260813182013_500x500.jpg'},
          {'name': 'Darshan Raval', 'image': 'https://c.saavncdn.com/artists/Darshan_Raval_006_20250807060352_500x500.jpg'},
          {'name': 'Neha Kakkar', 'image': 'https://c.saavncdn.com/artists/Neha_Kakkar_006_20230720072709_500x500.jpg'},
        ],
      };

      final langArtists = verifiedArtistsByLanguage[activeLanguage] ?? verifiedArtistsByLanguage['English']!;

      // 1. DYNAMIC ARTISTS BUILDER (Real 500x500 photos, verified and visible)
      final List<Artist> favArtists = [];
      final Set<String> seenFavNames = {};

      for (final name in preferredArtists) {
        final clean = name.trim();
        if (clean.isEmpty || seenFavNames.contains(clean.toLowerCase())) continue;
        seenFavNames.add(clean.toLowerCase());
        String dp = '';
        if (SaavnApiService.hasCuratedArtistPic(clean)) {
          dp = SaavnApiService.getCuratedArtistPic(clean);
        } else {
          final match = langArtists.firstWhere(
            (a) => a['name']!.toLowerCase() == clean.toLowerCase(),
            orElse: () => {'name': clean, 'image': ''},
          );
          dp = match['image'] ?? '';
          if (dp.isEmpty) {
            dp = await SaavnApiService.getArtistProfilePic(clean);
          }
        }
        favArtists.add(
          Artist(
            id: 'artist_${clean.toLowerCase().replaceAll(' ', '_')}',
            name: clean,
            imageUrl: dp.isNotEmpty ? dp : (SaavnApiService.hasCuratedArtistPic(clean) ? SaavnApiService.getCuratedArtistPic(clean) : ''),
            bio: '$clean verified artist on EXOTIC MUSIC.',
            language: activeLanguage,
            artistType: 'Artist',
            genre: 'Popular',
            monthlyListeners: 18500000,
          ),
        );
      }

      // If user had no preferred artists or fewer than 5, supplement with top verified language artists
      for (final a in langArtists) {
        final clean = a['name']!;
        if (!seenFavNames.contains(clean.toLowerCase()) && favArtists.length < 6) {
          seenFavNames.add(clean.toLowerCase());
          final dp = SaavnApiService.hasCuratedArtistPic(clean)
              ? SaavnApiService.getCuratedArtistPic(clean)
              : a['image']!;
          favArtists.add(
            Artist(
              id: 'artist_${clean.toLowerCase().replaceAll(' ', '_')}',
              name: clean,
              imageUrl: dp,
              bio: '$clean verified artist on EXOTIC MUSIC.',
              language: activeLanguage,
              artistType: 'Artist',
              genre: 'Popular',
              monthlyListeners: 22000000,
            ),
          );
        }
      }

      // 2. Gather ALL user followed artists (local library + SharedPreferences + Onboarding)
      final followedList = prefs.getStringList('followed_artists') ?? [];
      final preferredList = prefs.getStringList('user_preferred_artists') ?? [];
      final libraryFollowed = library.userArtists.map((a) => a.name).toList();

      final List<String> allUserArtistNames = [];
      final Set<String> seenAll = {};
      for (final a in [...followedList, ...libraryFollowed, ...preferredList]) {
        final clean = a.trim();
        if (clean.isNotEmpty && !seenAll.contains(clean.toLowerCase())) {
          seenAll.add(clean.toLowerCase());
          allUserArtistNames.add(clean);
        }
      }
      if (allUserArtistNames.isEmpty) {
        for (final a in langArtists) {
          allUserArtistNames.add(a['name']!);
        }
      }

      // 3. Pick MULTIPLE distinct artists dynamically so NO single artist dominates!
      final shuffledArtists = List<String>.from(allUserArtistNames)..shuffle();
      final String artist1 = shuffledArtists[0 % shuffledArtists.length];
      final String artist2 = shuffledArtists.length > 1 ? shuffledArtists[1 % shuffledArtists.length] : (langArtists.length > 1 ? langArtists[1]['name']! : artist1);
      final String artist3 = shuffledArtists.length > 2 ? shuffledArtists[2 % shuffledArtists.length] : (langArtists.length > 2 ? langArtists[2]['name']! : artist1);
      final String artist4 = shuffledArtists.length > 3 ? shuffledArtists[3 % shuffledArtists.length] : (langArtists.length > 3 ? langArtists[3]['name']! : artist2);
      final String artist5 = shuffledArtists.length > 4 ? shuffledArtists[4 % shuffledArtists.length] : (langArtists.length > 4 ? langArtists[4]['name']! : artist3);

      _lang1Name = activeLanguage;
      _primaryArtistName = artist1;
      _secondaryArtistName = artist2;

      final userName = prefs.getString('user_name') ?? 'Music Lover';
      NotificationService.requestPermission().then((_) {
        NotificationService.checkAndShowWelcomeNotification(activeLanguage, userName);
      });

      // Section specific queries based on target language
      final String queryTrending;
      final String queryPopular;
      final String queryToday;
      final String queryStarted;

      if (activeLanguage == 'English') {
        queryTrending = 'Die With A Smile Bruno Mars';
        queryPopular = 'Starboy The Weeknd';
        queryToday = 'Levitating Dua Lipa';
        queryStarted = 'Shape of You Ed Sheeran';
      } else if (activeLanguage == 'Punjabi') {
        queryTrending = 'Tauba Tauba Diljit Dosanjh';
        queryPopular = 'Winning Speech Karan Aujla';
        queryToday = 'Cheques Shubh';
        queryStarted = 'Softly Karan Aujla';
      } else {
        queryTrending = 'Kesariya Arijit Singh';
        queryPopular = 'Tum Hi Ho Arijit Singh';
        queryToday = 'Chaleya Arijit Singh';
        queryStarted = 'Raataan Lambiyan';
      }

      // Parallel fetch for all music sections with MULTI-ARTIST diversity & REAL clean albums
      final artist1SongsFuture = SaavnApiService.searchSongs(artist1, limit: 14);
      final artist2SongsFuture = SaavnApiService.searchSongs(artist2, limit: 14);
      final artist3SongsFuture = SaavnApiService.searchSongs(artist3, limit: 14);
      final artist4SongsFuture = SaavnApiService.searchSongs(artist4, limit: 14);
      final artist5SongsFuture = SaavnApiService.searchSongs(artist5, limit: 14);
      final albumsFuture = SaavnApiService.getCleanArtistAlbums(artist1, limit: 10);
      final albums2Future = SaavnApiService.getCleanArtistAlbums(artist2, limit: 10);
      final recommendedTodayFuture = SaavnApiService.searchSongs(queryToday, limit: 14);
      final toGetStartedFuture = SaavnApiService.searchSongs(queryStarted, limit: 14);
      final trendingFuture = SaavnApiService.searchSongs(queryTrending, limit: 14);
      final popularFuture = SaavnApiService.searchSongs(queryPopular, limit: 14);

      final results = await Future.wait([
        artist1SongsFuture,
        artist2SongsFuture,
        artist3SongsFuture,
        artist4SongsFuture,
        artist5SongsFuture,
        recommendedTodayFuture,
        toGetStartedFuture,
        trendingFuture,
        popularFuture,
        albumsFuture,
        albums2Future,
      ]);

      // Filter EVERY single list so ONLY songs of activeLanguage are included
      List<Song> filterPure(List<Song> raw) {
        return raw.where((s) => _isSongForLanguage(s, activeLanguage)).toList();
      }

      final a1Songs = filterPure(results[0] as List<Song>);
      final a2Songs = filterPure(results[1] as List<Song>);
      final a3Songs = filterPure(results[2] as List<Song>);
      final a4Songs = filterPure(results[3] as List<Song>);
      final a5Songs = filterPure(results[4] as List<Song>);
      final recToday = filterPure(results[5] as List<Song>);
      final startSongs = filterPure(results[6] as List<Song>);
      final trendSongs = filterPure(results[7] as List<Song>);
      final popSongs = filterPure(results[8] as List<Song>);
      final albums1 = results[9] as List<Map<String, dynamic>>;
      final albums2 = results[10] as List<Map<String, dynamic>>;
      final allFollowedAlbums = [...albums1, ...albums2];

      // =========================================================================
      // DIVERSE 10-ITEM QUICK PICKS BUILDER
      // - 4 from Liked / Playlists (Online only)
      // - 2 from Recents (Online only)
      // - 2-3 from different followed artists (NO single artist monopoly!)
      // - 1 DIRECT Artist card (real artist photo)
      // - 1 DIRECT Album/EP card (real studio album artwork, no dummy pics!)
      // =========================================================================
      final Set<String> seenQuickIds = {};

      // 1. Liked & Playlists (Target: 4) - ONLINE ONLY
      final List<Song> likedAndPlaylistSongs = [
        ...library.likedSongs.where((s) => !s.isLocal),
        ...library.userPlaylists.expand((p) => p.songs).where((s) => !s.isLocal),
      ];
      final List<Song> uniqueLiked = [];
      for (final s in likedAndPlaylistSongs) {
        if (!seenQuickIds.contains(s.id)) {
          seenQuickIds.add(s.id);
          uniqueLiked.add(s);
        }
      }
      uniqueLiked.shuffle();
      final selectedLiked = uniqueLiked.take(4).toList();

      // 2. Recent songs (Target: 2) - STRICTLY EXCLUDE LOCAL SONGS
      final List<Song> pickRecents = [];
      for (final s in library.recentlyPlayed) {
        if (s.isLocal) continue; // NEVER show local songs on Home Quick Picks
        if (!seenQuickIds.contains(s.id)) {
          seenQuickIds.add(s.id);
          pickRecents.add(s);
        }
      }
      pickRecents.shuffle();
      final selectedRecents = pickRecents.take(2).toList();

      // 3. User Selected / Followed Artists Songs (from distinct artists!)
      final List<Song> selectedArtistSongs = [];
      final List<List<Song>> artistPools = [a1Songs, a2Songs, a3Songs, a4Songs, a5Songs];
      for (final pool in artistPools) {
        final avail = pool.where((s) => !seenQuickIds.contains(s.id)).toList()..shuffle();
        if (avail.isNotEmpty) {
          seenQuickIds.add(avail.first.id);
          selectedArtistSongs.add(avail.first);
        }
      }

      // If needed, fill remainder from trending / popular hits
      final int neededSongFills = 8 - (selectedLiked.length + selectedRecents.length + selectedArtistSongs.length);
      final List<Song> fillers = [];
      if (neededSongFills > 0) {
        final fillPool = [...trendSongs, ...popSongs].where((s) => !seenQuickIds.contains(s.id)).toList()..shuffle();
        fillers.addAll(fillPool.take(neededSongFills));
        for (final s in fillers) { seenQuickIds.add(s.id); }
      }

      // 4. Direct Artist (1 item) - Rotate dynamically across user followed artists
      final List<Artist> availableDirectArtists = favArtists.isNotEmpty
          ? (List<Artist>.from(favArtists)..shuffle())
          : [];
      final Artist directArtist = availableDirectArtists.isNotEmpty
          ? availableDirectArtists.first
          : Artist(
              id: 'artist_dir',
              name: artist1,
              imageUrl: SaavnApiService.getCuratedArtistPic(artist1).isNotEmpty
                  ? SaavnApiService.getCuratedArtistPic(artist1)
                  : 'https://c.saavncdn.com/artists/Karan_Aujla_005_20260925061936_500x500.jpg',
              bio: '$artist1 on EXOTIC MUSIC.',
              language: activeLanguage,
              artistType: 'Artist',
              genre: 'Popular',
              monthlyListeners: 20000000,
            );

      // 5. Direct Album/EP (1 item) - Strictly real studio album with authentic artwork (NEVER dummy unsplash)
      Map<String, dynamic> directAlbum;
      final List<Map<String, dynamic>> realAlbumsPool = [];

      for (final alb in allFollowedAlbums) {
        final title = (alb['title'] ?? alb['name'] ?? '').toString().toLowerCase();
        final art = (alb['artist'] ?? '').toString().toLowerCase();
        // Skip compilations, soundtracks, or generic greatest hits
        if (title.contains('greatest hits') ||
            title.contains('best of') ||
            title.contains('soundtrack') ||
            title.contains('mashup') ||
            art.contains('various')) {
          continue;
        }
        final cover = (alb['coverUrl'] ?? alb['imageUrl'] ?? '').toString();
        if (cover.isNotEmpty && !cover.contains('unsplash.com')) {
          realAlbumsPool.add(alb);
        }
      }

      if (realAlbumsPool.isEmpty) {
        // Fallback to verified curated albums from the artists
        final c1 = SaavnApiService.getCuratedAlbumsForArtist(artist1);
        final c2 = SaavnApiService.getCuratedAlbumsForArtist(artist2);
        realAlbumsPool.addAll(c1);
        realAlbumsPool.addAll(c2);
      }

      if (realAlbumsPool.isNotEmpty) {
        realAlbumsPool.shuffle();
        directAlbum = realAlbumsPool.first;
      } else {
        final artPic = SaavnApiService.getCuratedArtistPic(artist1);
        directAlbum = {
          'id': 'album_studio_1',
          'title': '$artist1 Hits',
          'artist': artist1,
          'coverUrl': artPic.isNotEmpty ? artPic : 'https://c.saavncdn.com/artists/Karan_Aujla_005_20260925061936_500x500.jpg',
          'year': '2026',
        };
      }

      // Assemble EXACTLY 10 Quick Pick Items in a balanced, beautiful sequence
      final List<QuickPickEntry> constructed10Items = [];

      // Slot 1: Liked/Playlist song
      if (selectedLiked.isNotEmpty) {
        final s = selectedLiked.removeAt(0);
        constructed10Items.add(QuickPickEntry(title: s.title, subtitle: s.artist, imageUrl: s.coverUrl, song: s));
      }
      // Slot 2: DIRECT Artist tile
      constructed10Items.add(QuickPickEntry(
        title: directArtist.name,
        subtitle: 'Artist',
        imageUrl: directArtist.imageUrl,
        isArtist: true,
        artist: directArtist,
      ));
      // Slot 3: Recent song
      if (selectedRecents.isNotEmpty) {
        final s = selectedRecents.removeAt(0);
        constructed10Items.add(QuickPickEntry(title: s.title, subtitle: s.artist, imageUrl: s.coverUrl, song: s));
      }
      // Slot 4: Followed Artist song
      if (selectedArtistSongs.isNotEmpty) {
        final s = selectedArtistSongs.removeAt(0);
        constructed10Items.add(QuickPickEntry(title: s.title, subtitle: s.artist, imageUrl: s.coverUrl, song: s));
      }
      // Slot 5: Liked/Playlist song
      if (selectedLiked.isNotEmpty) {
        final s = selectedLiked.removeAt(0);
        constructed10Items.add(QuickPickEntry(title: s.title, subtitle: s.artist, imageUrl: s.coverUrl, song: s));
      }
      // Slot 6: DIRECT Album/EP tile (Real Album Cover)
      final String albumCover = (directAlbum['coverUrl'] ?? directAlbum['imageUrl'] ?? '').toString();
      constructed10Items.add(QuickPickEntry(
        title: directAlbum['title'] ?? 'Album',
        subtitle: 'Album • ${directAlbum['artist'] ?? ''}',
        imageUrl: albumCover,
        isAlbum: true,
        album: directAlbum,
      ));
      // Remaining 4 slots filled from Liked, Recents, Artist Songs, Fillers
      final remainingPool = [...selectedLiked, ...selectedRecents, ...selectedArtistSongs, ...fillers];
      for (final s in remainingPool) {
        if (constructed10Items.length >= 10) break;
        constructed10Items.add(QuickPickEntry(title: s.title, subtitle: s.artist, imageUrl: s.coverUrl, song: s));
      }

      // Gather song context for Quick Picks playback
      final List<Song> quickPicksSongList = constructed10Items.where((q) => q.song != null).map((q) => q.song!).toList();

      // Recommended for Today: rich personalized playlist (15-20 tracks across user preferences & followed artists)
      final List<Song> richRecToday = [
        ...library.likedSongs.where((s) => !s.isLocal),
        ...library.recentlyPlayed.where((s) => !s.isLocal),
        ...a1Songs.take(4),
        ...a2Songs.take(4),
        ...a3Songs.take(4),
        ...a4Songs.take(4),
        ...recToday,
      ];
      final List<Song> cleanRecToday = [];
      final Set<String> seenRec = {};
      for (final s in richRecToday) {
        if (!seenRec.contains(s.id) && _isSongForLanguage(s, activeLanguage)) {
          seenRec.add(s.id);
          cleanRecToday.add(s);
        }
      }
      cleanRecToday.shuffle();

      if (mounted) {
        setState(() {
          _userFavoriteArtists = favArtists;
          _quickPickItems = constructed10Items;
          _saavnQuickPicks = quickPicksSongList.isNotEmpty ? quickPicksSongList : a1Songs;
          _recommendedForYou = a2Songs.isNotEmpty ? a2Songs : a1Songs;
          _featuredReleases = a3Songs.isNotEmpty ? a3Songs : a2Songs;
          _recentFallback = a4Songs.isNotEmpty ? a4Songs : a1Songs;
          _albumsYouLike = allFollowedAlbums;
          _followedArtistsAlbums = allFollowedAlbums;
          _recommendedToday = cleanRecToday.isNotEmpty ? cleanRecToday : recToday;
          _toGetYouStarted = startSongs;
          if (favArtists.isNotEmpty) _suggestedArtists = favArtists;
          _basedOnLatest = a5Songs.isNotEmpty ? a5Songs : a3Songs;
          _trendingSongs = trendSongs;
          _popularSongs = popSongs;
          _isFetchingSaavn = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching JioSaavn home feed: $e');
      if (mounted) setState(() => _isFetchingSaavn = false);
    }
  }

  void _onFilterTap(String filter, {String? playlistId}) {
    if (_selectedFilter == filter && _selectedPlaylistId == playlistId) return;
    setState(() {
      _selectedFilter = filter;
      _selectedPlaylistId = playlistId;
      _isLoadingTab = true;
    });

    if (filter == 'Local' && _localSongs.isEmpty) {
      _loadLocalSongs();
    }

    // Brief loading transition
    Timer(const Duration(milliseconds: 180), () {
      if (mounted) {
        setState(() {
          _isLoadingTab = false;
        });
      }
    });
  }

  Future<void> _loadLocalSongs() async {
    setState(() => _isLoadingLocal = true);
    try {
      final songs = await LocalMusicService.scanDeviceAudioFiles();
      if (mounted) {
        setState(() {
          _localSongs = songs;
          _isLoadingLocal = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoadingLocal = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final playerProvider = Provider.of<AudioPlayerProvider>(context);
    final libraryProvider = Provider.of<MusicLibraryProvider>(context);
    final adminProvider = Provider.of<AdminProvider>(context);
    final settings = Provider.of<SettingsProvider>(context);

    final allAppSongs = adminProvider.allAppSongs;
    final playlists = adminProvider.playlistsCatalog;
    final artists = adminProvider.artistsCatalog;
    final albums = adminProvider.albumsCatalog;

    return Scaffold(
      backgroundColor: AppColors.background,
      endDrawer: const AppDrawer(),
      body: SafeArea(
        child: Column(
          children: [
            // ================= TOP HEADER (Filter Chips Left + Profile Avatar Right) =================
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  // Filter Chips: All, Music, Local, Favorite + Dynamic User Playlists (left side)
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      child: Row(
                        children: [
                          _buildFilterChip('All'),
                          const SizedBox(width: 8),
                          _buildFilterChip('Music'),
                          const SizedBox(width: 8),
                          _buildFilterChip('Local'),
                          const SizedBox(width: 8),
                          _buildFilterChip('Favorite'),
                          ...libraryProvider.userPlaylists.map((pl) => Padding(
                                padding: const EdgeInsets.only(left: 8),
                                child: _buildFilterChip(pl.title, playlistId: pl.id),
                              )),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),

                  // Circular Profile Avatar with user initial (top right, opens right endDrawer)
                  Builder(
                    builder: (btnCtx) => GestureDetector(
                      onTap: () => Scaffold.of(btnCtx).openEndDrawer(),
                      child: CircleAvatar(
                        radius: 17,
                        backgroundColor: AppColors.primary,
                        child: Text(
                          settings.username.isNotEmpty ? settings.username[0].toUpperCase() : 'U',
                          style: const TextStyle(
                            color: Colors.black,
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ================= MAIN CONTENT BODY (With Tab Transitions) =================
            Expanded(
              child: _isLoadingTab
                  ? const Center(
                      child: SizedBox(
                        width: 44,
                        height: 44,
                        child: CircularProgressIndicator(
                          strokeWidth: 3.5,
                          valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                        ),
                      ),
                    )
                  : CustomScrollView(
                      physics: const BouncingScrollPhysics(),
                      slivers: [
                        if (_selectedFilter == 'All') ..._buildAllTabSlivers(playerProvider, libraryProvider, adminProvider, allAppSongs, playlists, artists, albums),
                        if (_selectedFilter == 'Music') ..._buildMusicTabSlivers(playerProvider, libraryProvider, allAppSongs),
                        if (_selectedFilter == 'Local') ..._buildLocalTabSlivers(playerProvider, libraryProvider),
                        if (_selectedFilter == 'Favorite') ..._buildFavoriteTabSlivers(playerProvider, libraryProvider),
                        if (_selectedFilter == 'Playlist' && _selectedPlaylistId != null) ..._buildCustomPlaylistSlivers(
                          playerProvider,
                          libraryProvider,
                          libraryProvider.userPlaylists.firstWhere(
                            (p) => p.id == _selectedPlaylistId,
                            orElse: () => Playlist(id: '', title: 'Playlist', coverUrl: '', description: '', songs: []),
                          ),
                        ),

                        const SliverToBoxAdapter(child: SizedBox(height: 120)),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================================
  // 1. FILTER CHIPS
  // =========================================================================
  Widget _buildFilterChip(String label, {String? playlistId}) {
    final isSelected = playlistId != null
        ? (_selectedFilter == 'Playlist' && _selectedPlaylistId == playlistId)
        : (_selectedFilter == label);
    return GestureDetector(
      onTap: () => _onFilterTap(playlistId != null ? 'Playlist' : label, playlistId: playlistId),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : const Color(0xFF282828),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.black : Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  // =========================================================================
  // 2. TAB 1: ALL CONTENT
  // =========================================================================
  List<Widget> _buildAllTabSlivers(
    AudioPlayerProvider player,
    MusicLibraryProvider library,
    AdminProvider admin,
    List<Song> songs,
    List<Playlist> playlists,
    List<Artist> artists,
    List<Album> albums,
  ) {
    return [
      // 1. QUICK PICKS FOR YOU (Top - 10 Rebalanced Items)
      _buildSectionTitle('QUICK PICKS FOR YOU'),
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        sliver: SliverGrid(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            childAspectRatio: 3.0,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
          ),
          delegate: SliverChildListDelegate(
            _quickPickItems.isNotEmpty
                ? _quickPickItems.take(10).map((item) {
                    if (item.isArtist && item.artist != null) {
                      return _buildQuickTile(
                        title: item.title,
                        subtitle: 'Artist',
                        badge: 'Artist',
                        imageUrl: item.imageUrl,
                        isCircular: true,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ArtistProfileScreen(
                                artist: item.artist ??
                                    Artist(
                                      id: 'artist_${item.title.hashCode}',
                                      name: item.title,
                                      imageUrl: item.imageUrl,
                                      bio: 'Exotic Premier Verified Artist.',
                                      language: 'Punjabi',
                                      genre: 'Music',
                                    ),
                              ),
                            ),
                          );
                        },
                      );
                    } else if (item.isAlbum && item.album != null) {
                      final albumMap = item.album!;
                      return _buildQuickTile(
                        title: item.title,
                        subtitle: item.subtitle ?? 'Album',
                        badge: 'Album',
                        imageUrl: item.imageUrl,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => PlaylistDetailScreen(
                                playlist: Playlist(
                                  id: albumMap['id']?.toString() ?? 'album_${item.title.hashCode}',
                                  title: albumMap['name'] ?? item.title,
                                  description: albumMap['artist'] ?? '',
                                  coverUrl: albumMap['imageUrl'] ?? item.imageUrl,
                                  songs: [],
                                ),
                              ),
                            ),
                          );
                        },
                      );
                    } else if (item.song != null) {
                      return _buildQuickTile(
                        title: item.title,
                        subtitle: item.subtitle,
                        imageUrl: item.imageUrl,
                        onTap: () => player.playSong(item.song!, contextPlaylist: _saavnQuickPicks),
                      );
                    } else {
                      return _buildQuickTile(
                        title: item.title,
                        imageUrl: item.imageUrl,
                        onTap: () {},
                      );
                    }
                  }).toList()
                : List.generate(
                    10,
                    (i) => Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFF242424),
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ),
          ),
        ),
      ),

      // 2. Your favourite artists (Directly below Quick Picks)
      if (_userFavoriteArtists.isNotEmpty) ...[
        _buildSectionTitle('Your favourite artists'),
        SliverToBoxAdapter(
          child: SizedBox(
            height: 155,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _userFavoriteArtists.length,
              itemBuilder: (context, index) {
                final artist = _userFavoriteArtists[index];
                final artPic = SaavnApiService.hasCuratedArtistPic(artist.name)
                    ? SaavnApiService.getCuratedArtistPic(artist.name)
                    : (artist.imageUrl.isNotEmpty && !artist.imageUrl.contains('unsplash.com') ? artist.imageUrl : '');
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
                    width: 105,
                    margin: const EdgeInsets.only(right: 14),
                    child: Column(
                      children: [
                        ClipOval(
                          child: artPic.isNotEmpty
                              ? Image.network(
                                  artPic,
                                  width: 88,
                                  height: 88,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => Container(
                                    width: 88,
                                    height: 88,
                                    decoration: const BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: AppColors.primaryGradient,
                                    ),
                                    child: Center(
                                      child: Text(
                                        artist.name.isNotEmpty ? artist.name[0].toUpperCase() : 'A',
                                        style: const TextStyle(
                                          color: Colors.black,
                                          fontSize: 26,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ),
                                  ),
                                )
                              : Container(
                                  width: 88,
                                  height: 88,
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: AppColors.primaryGradient,
                                  ),
                                  child: Center(
                                    child: Text(
                                      artist.name.isNotEmpty ? artist.name[0].toUpperCase() : 'A',
                                      style: const TextStyle(
                                        color: Colors.black,
                                        fontSize: 26,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          artist.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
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
        ),
      ],

      // 3. Recommended for you
      if (_recommendedForYou.isNotEmpty) ...[
        _buildSectionTitle('Recommended for you'),
        SliverToBoxAdapter(
          child: SizedBox(
            height: 220,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _recommendedForYou.length,
              itemBuilder: (context, index) {
                final s = _recommendedForYou[index];
                return _buildRecommendedCard(
                  type: 'FOR YOU',
                  title: s.title,
                  artist: s.artist,
                  imageUrl: s.coverUrl,
                  onTap: () => player.playSong(s, contextPlaylist: _recommendedForYou),
                );
              },
            ),
          ),
        ),
      ],

      // 4. Featured Releases
      if (_featuredReleases.isNotEmpty) ...[
        _buildSectionTitle('Featured Releases'),
        SliverToBoxAdapter(
          child: SizedBox(
            height: 220,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _featuredReleases.length,
              itemBuilder: (context, index) {
                final s = _featuredReleases[index];
                return _buildRecommendedCard(
                  type: 'NEW RELEASE',
                  title: s.title,
                  artist: s.artist,
                  imageUrl: s.coverUrl,
                  onTap: () => player.playSong(s, contextPlaylist: _featuredReleases),
                );
              },
            ),
          ),
        ),
      ],

      // 5. RECENT
      _buildSectionTitle('RECENT'),
      SliverToBoxAdapter(
        child: SizedBox(
          height: 220,
          child: Builder(
            builder: (context) {
              final recentOnline = library.recentlyPlayed.where((s) => !s.isLocal).toList();
              if (recentOnline.isNotEmpty) {
                return ListView.builder(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: recentOnline.length,
                  itemBuilder: (context, index) {
                    final s = recentOnline[index];
                    return _buildRecommendedCard(
                      type: 'HISTORY',
                      title: s.title,
                      artist: s.artist,
                      imageUrl: s.coverUrl,
                      onTap: () => player.playSong(s, contextPlaylist: recentOnline),
                    );
                  },
                );
              }
              return ListView.builder(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _recentFallback.length,
                itemBuilder: (context, index) {
                  final s = _recentFallback[index];
                  return _buildRecommendedCard(
                    type: 'RECENT HITS',
                    title: s.title,
                    artist: s.artist,
                    imageUrl: s.coverUrl,
                    onTap: () => player.playSong(s, contextPlaylist: _recentFallback),
                  );
                },
              );
            },
          ),
        ),
      ),

      // 6. Albums you like
      if (_albumsYouLike.isNotEmpty) ...[
        _buildSectionTitle('Albums you like'),
        SliverToBoxAdapter(
          child: SizedBox(
            height: 215,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _albumsYouLike.length,
              itemBuilder: (context, index) {
                final alb = _albumsYouLike[index];
                final cover = alb['coverUrl']?.toString() ?? '';
                final title = alb['title']?.toString() ?? 'Album';
                final artist = alb['artist']?.toString() ?? '';
                final year = alb['year']?.toString() ?? '';

                return GestureDetector(
                  onTap: () async {
                    final albumData = await SaavnApiService.getAlbumDetails(alb['id']?.toString() ?? '');
                    if (albumData != null && albumData['songs'] != null) {
                      final albSongs = List<Song>.from(albumData['songs']);
                      if (albSongs.isNotEmpty) {
                        player.playPlaylist(albSongs);
                      }
                    }
                  },
                  child: Container(
                    width: 145,
                    margin: const EdgeInsets.only(right: 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(
                            cover,
                            width: 145,
                            height: 140,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              width: 145,
                              height: 140,
                              color: const Color(0xFF282828),
                              child: const Icon(Icons.album, color: AppColors.primary, size: 40),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$artist ${year.isNotEmpty ? "• $year" : ""}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],

      // 7. Recommended for today
      if (_recommendedToday.isNotEmpty) ...[
        _buildSectionTitle('Recommended for today'),
        SliverToBoxAdapter(
          child: SizedBox(
            height: 220,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _recommendedToday.length,
              itemBuilder: (context, index) {
                final s = _recommendedToday[index];
                return _buildRecommendedCard(
                  type: 'DAILY MIX',
                  title: s.title,
                  artist: s.artist,
                  imageUrl: s.coverUrl,
                  onTap: () => player.playSong(s, contextPlaylist: _recommendedToday),
                );
              },
            ),
          ),
        ),
      ],

      // 8. To get you started
      if (_toGetYouStarted.isNotEmpty) ...[
        _buildSectionTitle('To get you started'),
        SliverToBoxAdapter(
          child: SizedBox(
            height: 220,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _toGetYouStarted.length,
              itemBuilder: (context, index) {
                final s = _toGetYouStarted[index];
                return _buildRecommendedCard(
                  type: 'ESSENTIALS',
                  title: s.title,
                  artist: s.artist,
                  imageUrl: s.coverUrl,
                  onTap: () => player.playSong(s, contextPlaylist: _toGetYouStarted),
                );
              },
            ),
          ),
        ),
      ],
    ];
  }

  // =========================================================================
  // 3. TAB 2: MUSIC (Featured Music & Latest Releases)
  // =========================================================================
  List<Widget> _buildMusicTabSlivers(AudioPlayerProvider player, MusicLibraryProvider library, List<Song> songs) {
    return [
      // 10-Card Quick Picks
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverGrid(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            childAspectRatio: 3.0,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
          ),
          delegate: SliverChildListDelegate(
            _quickPickItems.isNotEmpty
                ? _quickPickItems.take(10).map((item) {
                    if (item.isArtist && item.artist != null) {
                      return _buildQuickTile(
                        title: item.title,
                        subtitle: 'Artist',
                        badge: 'Artist',
                        imageUrl: item.imageUrl,
                        isCircular: true,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ArtistProfileScreen(
                                artist: item.artist ??
                                    Artist(
                                      id: 'artist_${item.title.hashCode}',
                                      name: item.title,
                                      imageUrl: item.imageUrl,
                                      bio: 'Exotic Premier Verified Artist.',
                                      language: 'Punjabi',
                                      genre: 'Music',
                                    ),
                              ),
                            ),
                          );
                        },
                      );
                    } else if (item.isAlbum && item.album != null) {
                      final albumMap = item.album!;
                      return _buildQuickTile(
                        title: item.title,
                        subtitle: item.subtitle ?? 'Album',
                        badge: 'Album',
                        imageUrl: item.imageUrl,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => PlaylistDetailScreen(
                                playlist: Playlist(
                                  id: albumMap['id']?.toString() ?? 'album_${item.title.hashCode}',
                                  title: albumMap['name'] ?? item.title,
                                  description: albumMap['artist'] ?? '',
                                  coverUrl: albumMap['imageUrl'] ?? item.imageUrl,
                                  songs: [],
                                ),
                              ),
                            ),
                          );
                        },
                      );
                    } else if (item.song != null) {
                      return _buildQuickTile(
                        title: item.title,
                        subtitle: item.subtitle,
                        imageUrl: item.imageUrl,
                        onTap: () => player.playSong(item.song!, contextPlaylist: _saavnQuickPicks),
                      );
                    } else {
                      return _buildQuickTile(
                        title: item.title,
                        imageUrl: item.imageUrl,
                        onTap: () {},
                      );
                    }
                  }).toList()
                : List.generate(
                    10,
                    (i) => Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFF242424),
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ),
          ),
        ),
      ),

      // Recommended for Today (Personalized rich playlist)
      _buildSectionTitle('Recommended for today'),
      SliverToBoxAdapter(
        child: SizedBox(
          height: 220,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _recommendedToday.length,
            itemBuilder: (context, index) {
              final song = _recommendedToday[index];
              return _buildRecommendedCard(
                type: 'DAILY MIX',
                title: song.title,
                artist: song.artist,
                imageUrl: song.coverUrl,
                onTap: () => player.playSong(song, contextPlaylist: _recommendedToday),
              );
            },
          ),
        ),
      ),

      // Latest Releases (Albums/EPs from user followed artists or trending)
      _buildSectionTitle('Latest releases'),
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverList(
          delegate: SliverChildListDelegate(
            _followedArtistsAlbums.isNotEmpty
                ? _followedArtistsAlbums.take(6).map((alb) {
                    final albTitle = alb['name'] ?? '';
                    final albArtist = alb['artist'] ?? '';
                    final albImg = alb['imageUrl'] ?? '';
                    final albId = alb['id'];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _buildLatestReleaseCard(
                        title: albArtist,
                        subtitle: albTitle,
                        trackInfo: 'Album / EP • $albArtist',
                        imageUrl: albImg,
                        previewText: 'View Album',
                        onPreview: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => PlaylistDetailScreen(
                                playlist: Playlist(
                                  id: albId?.toString() ?? 'album_${albTitle.hashCode}',
                                  title: albTitle,
                                  description: albArtist,
                                  coverUrl: albImg,
                                  songs: [],
                                ),
                              ),
                            ),
                          );
                        },
                        onPlay: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => PlaylistDetailScreen(
                                playlist: Playlist(
                                  id: albId?.toString() ?? 'album_${albTitle.hashCode}',
                                  title: albTitle,
                                  description: albArtist,
                                  coverUrl: albImg,
                                  songs: [],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  }).toList()
                : _trendingSongs.take(4).map((s) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _buildLatestReleaseCard(
                        title: s.artist,
                        subtitle: s.title,
                        trackInfo: 'Single • ${s.album}',
                        imageUrl: s.coverUrl,
                        previewText: 'Play Track',
                        onPreview: () => player.playSong(s, contextPlaylist: _trendingSongs),
                        onPlay: () => player.playSong(s, contextPlaylist: _trendingSongs),
                      ),
                    );
                  }).toList(),
          ),
        ),
      ),
    ];
  }

  // =========================================================================
  // LOCAL MUSIC TAB SLIVERS
  // =========================================================================
  List<Widget> _buildLocalTabSlivers(AudioPlayerProvider player, MusicLibraryProvider library) {
    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Local Music',
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Colors.white),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${_localSongs.length} songs on your device',
                        style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.refresh, color: AppColors.primary, size: 24),
                    tooltip: 'Rescan Device',
                    onPressed: _loadLocalSongs,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (_localSongs.isNotEmpty)
                Row(
                  children: [
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
                      ),
                      icon: const Icon(Icons.play_arrow, color: Colors.black, size: 22),
                      label: const Text('Play All', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      onPressed: () => player.playPlaylist(_localSongs),
                    ),
                    const SizedBox(width: 10),
                    IconButton(
                      icon: const Icon(Icons.shuffle, color: AppColors.primary, size: 24),
                      tooltip: 'Playback Mode',
                      onPressed: () {
                        if (!player.isPlaying) {
                          player.playPlaylist(_localSongs);
                        }
                        PlaybackModeSheet.show(context);
                      },
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
      if (_isLoadingLocal)
        const SliverFillRemaining(
          child: Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          ),
        )
      else if (_localSongs.isEmpty)
        SliverFillRemaining(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.folder_open, size: 54, color: AppColors.textMuted),
                const SizedBox(height: 12),
                const Text('No local audio files found', style: TextStyle(color: Colors.white70, fontSize: 15)),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  ),
                  icon: const Icon(Icons.search, color: Colors.black),
                  label: const Text('Scan Storage', style: TextStyle(fontWeight: FontWeight.bold)),
                  onPressed: _loadLocalSongs,
                ),
              ],
            ),
          ),
        )
      else
        SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) {
              final song = _localSongs[index];
              final isPlaying = player.currentSong?.id == song.id;
              final isLiked = library.isLiked(song.id);

              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                decoration: BoxDecoration(
                  color: isPlaying ? AppColors.primary.withOpacity(0.08) : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Container(
                      width: 44,
                      height: 44,
                      color: const Color(0xFF282828),
                      child: const Icon(Icons.music_note, color: AppColors.primary, size: 22),
                    ),
                  ),
                  title: Text(
                    song.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isPlaying ? AppColors.primary : Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  subtitle: Text(
                    song.artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                  ),
                  trailing: IconButton(
                    icon: Icon(
                      isLiked ? Icons.favorite : Icons.favorite_border,
                      color: isLiked ? AppColors.primary : AppColors.textMuted,
                      size: 20,
                    ),
                    onPressed: () => library.toggleLike(song),
                  ),
                  onTap: () => player.playSong(song, contextPlaylist: _localSongs),
                ),
              );
            },
            childCount: _localSongs.length,
          ),
        ),
    ];
  }

  // =========================================================================
  // FAVORITE SONGS TAB SLIVERS
  // =========================================================================
  List<Widget> _buildFavoriteTabSlivers(AudioPlayerProvider player, MusicLibraryProvider library) {
    final liked = library.likedSongs;
    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Favorite Songs',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Colors.white),
              ),
              const SizedBox(height: 4),
              Text(
                '${liked.length} songs you love',
                style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
              ),
              const SizedBox(height: 14),
              if (liked.isNotEmpty)
                Row(
                  children: [
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
                      ),
                      icon: const Icon(Icons.play_arrow, color: Colors.black, size: 22),
                      label: const Text('Play All', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      onPressed: () => player.playPlaylist(liked),
                    ),
                    const SizedBox(width: 10),
                    IconButton(
                      icon: const Icon(Icons.shuffle, color: AppColors.primary, size: 24),
                      tooltip: 'Playback Mode',
                      onPressed: () {
                        if (!player.isPlaying) {
                          player.playPlaylist(liked);
                        }
                        PlaybackModeSheet.show(context);
                      },
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
      if (liked.isEmpty)
        const SliverFillRemaining(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.favorite_border, size: 54, color: AppColors.textMuted),
                SizedBox(height: 12),
                Text('No favorite tracks yet', style: TextStyle(color: Colors.white70, fontSize: 15)),
                SizedBox(height: 6),
                Text('Tap the heart icon on any song to save it here', style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
              ],
            ),
          ),
        )
      else
        SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) {
              final song = liked[index];
              final isPlaying = player.currentSong?.id == song.id;

              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                decoration: BoxDecoration(
                  color: isPlaying ? AppColors.primary.withOpacity(0.08) : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Image.network(
                      song.coverUrl,
                      width: 44,
                      height: 44,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        width: 44,
                        height: 44,
                        color: const Color(0xFF282828),
                        child: const Icon(Icons.music_note, color: Colors.white54, size: 20),
                      ),
                    ),
                  ),
                  title: Text(
                    song.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isPlaying ? AppColors.primary : Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  subtitle: Text(
                    song.artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.favorite, color: AppColors.primary, size: 20),
                    onPressed: () => library.toggleLike(song),
                  ),
                  onTap: () => player.playSong(song, contextPlaylist: liked),
                ),
              );
            },
            childCount: liked.length,
          ),
        ),
    ];
  }

  // =========================================================================
  // CUSTOM USER PLAYLIST TAB SLIVERS
  // =========================================================================
  List<Widget> _buildCustomPlaylistSlivers(AudioPlayerProvider player, MusicLibraryProvider library, Playlist playlist) {
    final songs = playlist.songs;
    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      playlist.coverUrl,
                      width: 70,
                      height: 70,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        width: 70,
                        height: 70,
                        color: const Color(0xFF282828),
                        child: const Icon(Icons.queue_music, color: AppColors.primary, size: 36),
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
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Colors.white),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${songs.length} tracks • ${playlist.description.isNotEmpty ? playlist.description : "Custom Playlist"}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (songs.isNotEmpty)
                Row(
                  children: [
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
                      ),
                      icon: const Icon(Icons.play_arrow, color: Colors.black, size: 22),
                      label: const Text('Play All', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      onPressed: () => player.playPlaylist(songs),
                    ),
                    const SizedBox(width: 10),
                    IconButton(
                      icon: const Icon(Icons.shuffle, color: AppColors.primary, size: 24),
                      tooltip: 'Playback Mode',
                      onPressed: () {
                        if (!player.isPlaying) {
                          player.playPlaylist(songs);
                        }
                        PlaybackModeSheet.show(context);
                      },
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
      if (songs.isEmpty)
        const SliverFillRemaining(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.queue_music, size: 54, color: AppColors.textMuted),
                SizedBox(height: 12),
                Text('No songs in this playlist yet', style: TextStyle(color: Colors.white70, fontSize: 15)),
              ],
            ),
          ),
        )
      else
        SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) {
              final song = songs[index];
              final isPlaying = player.currentSong?.id == song.id;
              final isLiked = library.isLiked(song.id);

              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                decoration: BoxDecoration(
                  color: isPlaying ? AppColors.primary.withOpacity(0.08) : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Image.network(
                      song.coverUrl,
                      width: 44,
                      height: 44,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        width: 44,
                        height: 44,
                        color: const Color(0xFF282828),
                        child: const Icon(Icons.music_note, color: Colors.white54, size: 20),
                      ),
                    ),
                  ),
                  title: Text(
                    song.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isPlaying ? AppColors.primary : Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  subtitle: Text(
                    song.artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                  ),
                  trailing: IconButton(
                    icon: Icon(
                      isLiked ? Icons.favorite : Icons.favorite_border,
                      color: isLiked ? AppColors.primary : AppColors.textMuted,
                      size: 20,
                    ),
                    onPressed: () => library.toggleLike(song),
                  ),
                  onTap: () => player.playSong(song, contextPlaylist: songs),
                ),
              );
            },
            childCount: songs.length,
          ),
        ),
    ];
  }

  // =========================================================================
  // 4. TAB 3: PODCASTS (From video frame 00:10 to 00:12)
  // =========================================================================
  List<Widget> _buildPodcastsTabSlivers(AudioPlayerProvider player) {
    return [
      _buildSectionTitle('Latest episodes'),
      SliverToBoxAdapter(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: const Color(0xFF242424),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              // Overlapping podcast artwork badges
              SizedBox(
                height: 70,
                width: 140,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned(
                      left: 10,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: Image.network('https://images.unsplash.com/photo-1590602847861-f357a9332bbc?q=80&w=150', width: 44, height: 44, fit: BoxFit.cover),
                      ),
                    ),
                    Positioned(
                      right: 10,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: Image.network('https://images.unsplash.com/photo-1511671782779-c97d3d27a1d4?q=80&w=150', width: 44, height: 44, fit: BoxFit.cover),
                      ),
                    ),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network('https://images.unsplash.com/photo-1470225620780-dba8ba36b745?q=80&w=150', width: 56, height: 56, fit: BoxFit.cover),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'You haven\'t followed any podcasts yet',
                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              const Text(
                'Follow your favourites to stay up to date.',
                style: TextStyle(color: Colors.white60, fontSize: 12),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
                ),
                onPressed: () {},
                child: const Text('Browse podcasts', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              ),
            ],
          ),
        ),
      ),

      // Videos You Might Like (From video frame 00:10)
      _buildSectionTitle('Videos you might like'),
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverList(
          delegate: SliverChildListDelegate([
            _buildVideoCard(
              title: 'Stories Only Kids Will Understand!',
              channel: 'His Story: Animation Stories • 16 Oct • 1L+ plays',
              duration: '36:11',
              thumbnailUrl: 'https://images.unsplash.com/photo-1509198397868-475647b2a1e5?q=80&w=600',
            ),
            const SizedBox(height: 14),
            _buildVideoCard(
              title: 'Men\'s Health & Life Advice with Ranveer',
              channel: 'The Ranveer Show (TRS) • 2L+ plays',
              duration: '08:09',
              thumbnailUrl: 'https://images.unsplash.com/photo-1518609878373-06d740f60d8b?q=80&w=600',
            ),
          ]),
        ),
      ),
    ];
  }

  // =========================================================================
  // 5. TAB 4: AUDIOBOOKS (From video frame 00:14 to 00:15)
  // =========================================================================
  List<Widget> _buildAudiobooksTabSlivers(AudioPlayerProvider player) {
    return [
      _buildSectionTitle('Audiobooks for you'),
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverList(
          delegate: SliverChildListDelegate([
            _buildAudiobookCard(
              title: 'The Art of Seduction (Unabridged)',
              author: 'Robert Greene • 18 Oct 2024 • 9 hrs 12 mins',
              description: 'The Art of Seduction is an indispensable primer of persuasion that reveals one of history\'s greatest weapons...',
              coverUrl: 'https://images.unsplash.com/photo-1544716278-ca5e3f4abd8c?q=80&w=400',
              onPreview: () => _playTrackByTitle(player, 'Starboy (Exotic Edit)'),
            ),
            const SizedBox(height: 14),
            _buildAudiobookCard(
              title: '12 Laws of Karma',
              author: 'Manhardeep Singh • 4 Jun 2024 • 57 mins',
              description: 'Life repeating the same old patterns? Embrace these 12 Laws of Karma to manifest a new version of yourself...',
              coverUrl: 'https://images.unsplash.com/photo-1512820790803-83ca734da794?q=80&w=400',
              onPreview: () => _playTrackByTitle(player, 'Midnight City Beats'),
            ),
          ]),
        ),
      ),
    ];
  }

  // =========================================================================
  // WIDGET HELPERS (Exotic Clean Styling)
  // =========================================================================
  Widget _buildSubChip(String label) {
    final isSelected = _musicSubFilter == label;
    return GestureDetector(
      onTap: () {
        setState(() {
          _musicSubFilter = label;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : const Color(0xFF242424),
          borderRadius: BorderRadius.circular(16),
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

  Widget _buildSectionTitle(String title) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 22, 16, 12),
        child: Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.4,
          ),
        ),
      ),
    );
  }

  Widget _buildQuickTile({
    required String title,
    String? subtitle,
    required String imageUrl,
    bool isCircular = false,
    String? badge,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF282828),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Row(
          children: [
            if (isCircular)
              Padding(
                padding: const EdgeInsets.all(4.0),
                child: ClipOval(
                  child: Image.network(
                    imageUrl,
                    width: 44,
                    height: 44,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      width: 44,
                      height: 44,
                      color: const Color(0xFF383838),
                      child: const Icon(Icons.person, color: AppColors.primary, size: 24),
                    ),
                  ),
                ),
              )
            else
              ClipRRect(
                borderRadius: const BorderRadius.horizontal(left: Radius.circular(4)),
                child: Image.network(
                  imageUrl,
                  width: 52,
                  height: 52,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    width: 52,
                    height: 52,
                    color: const Color(0xFF383838),
                    child: const Icon(Icons.music_note, color: Colors.white54, size: 22),
                  ),
                ),
              ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (badge != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 2),
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(3),
                      ),
                      child: Text(
                        badge.toUpperCase(),
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 8.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  Text(
                    title,
                    maxLines: badge != null || subtitle != null ? 1 : 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 11.5,
                      height: 1.2,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 6),
          ],
        ),
      ),
    );
  }

  Widget _buildRecommendedCard({
    required String type,
    required String title,
    required String artist,
    required String imageUrl,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 145,
        margin: const EdgeInsets.only(right: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(imageUrl, width: 145, height: 145, fit: BoxFit.cover),
            ),
            const SizedBox(height: 8),
            Text(
              type,
              style: const TextStyle(color: Colors.white54, fontSize: 10, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 2),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
            ),
            Text(
              artist,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white60, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLatestReleaseCard({
    required String title,
    required String subtitle,
    required String trackInfo,
    required String imageUrl,
    required String previewText,
    required VoidCallback onPreview,
    required VoidCallback onPlay,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF242424),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: Image.network(imageUrl, width: 64, height: 64, fit: BoxFit.cover),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                    const SizedBox(height: 3),
                    Text(subtitle, style: const TextStyle(color: Colors.white60, fontSize: 12)),
                    const SizedBox(height: 2),
                    Text(trackInfo, style: const TextStyle(color: Colors.white60, fontSize: 12)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              GestureDetector(
                onTap: onPreview,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(
                    color: const Color(0xFF333333),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.volume_up, color: Colors.white, size: 16),
                      const SizedBox(width: 6),
                      Text(previewText, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              const Icon(Icons.add_circle_outline, color: Colors.white70, size: 24),
              const SizedBox(width: 16),
              GestureDetector(
                onTap: onPlay,
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  child: const Icon(Icons.play_arrow, color: Colors.black, size: 22),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildVideoCard({
    required String title,
    required String channel,
    required String duration,
    required String thumbnailUrl,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF242424),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
                child: Image.network(thumbnailUrl, height: 180, width: double.infinity, fit: BoxFit.cover),
              ),
              Positioned(
                top: 10,
                left: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: Colors.black.withOpacity(0.7), borderRadius: BorderRadius.circular(4)),
                  child: Text(duration, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                ),
              ),
              Positioned(
                top: 10,
                right: 10,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(color: Colors.black.withOpacity(0.7), shape: BoxShape.circle),
                  child: const Icon(Icons.volume_off, color: Colors.white, size: 16),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 4),
                Text(channel, style: const TextStyle(color: Colors.white60, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAudiobookCard({
    required String title,
    required String author,
    required String description,
    required String coverUrl,
    required VoidCallback onPreview,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF242424),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: Image.network(coverUrl, width: 80, height: 80, fit: BoxFit.cover),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                    const SizedBox(height: 4),
                    Text(author, style: const TextStyle(color: Colors.white60, fontSize: 12)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(description, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 14),
          Row(
            children: [
              GestureDetector(
                onTap: onPreview,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(
                    color: const Color(0xFF333333),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.volume_up, color: Colors.white, size: 16),
                      SizedBox(width: 6),
                      Text('Preview audiobook', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              const Icon(Icons.add_circle_outline, color: Colors.white70, size: 24),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDynamicSectionContent(
    String sectionTitle,
    List<Artist> artists,
    List<Song> allAppSongs,
    List<Playlist> playlists,
    List<Album> albums,
    AudioPlayerProvider player,
  ) {
    final lower = sectionTitle.toLowerCase();
    if (lower.contains('artist')) {
      return ListView.builder(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: artists.length,
        itemBuilder: (context, index) {
          final artist = artists[index];
          final artPic = SaavnApiService.hasCuratedArtistPic(artist.name)
              ? SaavnApiService.getCuratedArtistPic(artist.name)
              : (artist.imageUrl.isNotEmpty && !artist.imageUrl.contains('unsplash.com') ? artist.imageUrl : '');
          return GestureDetector(
            onTap: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => ArtistProfileScreen(artist: artist)));
            },
            child: Container(
              width: 110,
              margin: const EdgeInsets.only(right: 14),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 42,
                    backgroundColor: const Color(0xFF242424),
                    backgroundImage: artPic.isNotEmpty
                        ? NetworkImage(artPic)
                        : null,
                    child: artPic.isEmpty
                        ? Text(
                            artist.name.isNotEmpty ? artist.name[0].toUpperCase() : 'A',
                            style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 24),
                          )
                        : null,
                  ),
                  const SizedBox(height: 6),
                  Text(artist.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                  const Text('Artist', style: TextStyle(color: AppColors.textSecondary, fontSize: 10)),
                ],
              ),
            ),
          );
        },
      );
    } else {
      return ListView.builder(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: allAppSongs.length,
        itemBuilder: (context, index) {
          final song = allAppSongs[index];
          return GestureDetector(
            onTap: () => player.playSong(song, contextPlaylist: allAppSongs),
            child: Container(
              width: 130,
              margin: const EdgeInsets.only(right: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(song.coverUrl, width: 130, height: 120, fit: BoxFit.cover),
                  ),
                  const SizedBox(height: 6),
                  Text(song.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                  Text(song.artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.textSecondary, fontSize: 10)),
                ],
              ),
            ),
          );
        },
      );
    }
  }

  void _playTrackByTitle(AudioPlayerProvider player, String title) {
    final match = player.playlist.firstWhere(
      (s) => s.title.toLowerCase().contains(title.toLowerCase()),
      orElse: () => player.playlist.first,
    );
    player.playSong(match);
  }
}
