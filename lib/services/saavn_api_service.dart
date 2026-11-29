import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/song_model.dart';
import '../models/playlist_model.dart';
import '../models/artist_model.dart';

class SaavnApiService {
  static const String baseUrl = 'https://jiosaavn-api-lc4i.onrender.com';
  static Timer? _keepAliveTimer;

  /// Call on app startup to wake up the Render service and keep it alive with 9-min heartbeat
  static Future<void> pingServer() async {
    _sendPing();
    _keepAliveTimer?.cancel();
    _keepAliveTimer = Timer.periodic(const Duration(minutes: 9), (_) {
      _sendPing();
    });
  }

  static Future<void> _sendPing() async {
    try {
      await http.get(Uri.parse(baseUrl)).timeout(const Duration(seconds: 8));
      debugPrint('SaavnApiService: Server pinged successfully');
    } catch (e) {
      debugPrint('SaavnApiService: Server ping background: $e');
    }
  }

  /// 1. Direct Song Search (Immediate 320kbps Playable Stream)
  /// Endpoint: /api/search/songs?query={query}&page={page}&limit={limit}
  static Future<List<Song>> searchSongs(String query, {int page = 0, int limit = 20}) async {
    final cleanQuery = query.trim();
    if (cleanQuery.isEmpty) return [];

    try {
      final uri = Uri.parse('$baseUrl/api/search/songs?query=${Uri.encodeComponent(cleanQuery)}&page=$page&limit=$limit');
      final res = await http.get(uri).timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) return [];

      final data = jsonDecode(res.body);
      final List results = data['data']?['results'] ?? [];
      return results.map((e) => Song.fromSaavnJson(e)).toList();
    } catch (e) {
      debugPrint('SaavnApiService.searchSongs error: $e');
      return [];
    }
  }

  /// 2. Global Search (All categories: Songs, Albums, Artists, Playlists)
  /// Endpoint: /api/search?query={query}
  static Future<Map<String, dynamic>> globalSearch(String query) async {
    final cleanQuery = query.trim();
    if (cleanQuery.isEmpty) return {};

    try {
      final uri = Uri.parse('$baseUrl/api/search?query=${Uri.encodeComponent(cleanQuery)}');
      final res = await http.get(uri).timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) return {};

      final data = jsonDecode(res.body)['data'] ?? {};
      final songsList = (data['songs']?['results'] as List? ?? [])
          .map((e) => Song.fromSaavnGlobalJson(e))
          .toList();

      return {
        'songs': songsList,
        'albums': data['albums']?['results'] ?? [],
        'artists': data['artists']?['results'] ?? [],
        'playlists': data['playlists']?['results'] ?? [],
      };
    } catch (e) {
      debugPrint('SaavnApiService.globalSearch error: $e');
      return {};
    }
  }

  /// 3. Get Single Full Song by ID (Resolves downloadUrl for Global Search taps)
  /// Endpoint: /api/songs/{id}
  static Future<Song?> getSongById(String songId) async {
    if (songId.trim().isEmpty) return null;

    try {
      final uri = Uri.parse('$baseUrl/api/songs/${songId.trim()}');
      final res = await http.get(uri).timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return null;

      final data = jsonDecode(res.body);
      final List list = data['data'] ?? [];
      if (list.isEmpty) return null;
      return Song.fromSaavnJson(list.first);
    } catch (e) {
      debugPrint('SaavnApiService.getSongById error: $e');
      return null;
    }
  }

  /// 4. Auto-Play / Radio Similar Song Suggestions
  /// Endpoint: /api/songs/{id}/suggestions?limit={limit}
  static Future<List<Song>> getSuggestions(String songId, {int limit = 15}) async {
    if (songId.trim().isEmpty) return [];

    try {
      final uri = Uri.parse('$baseUrl/api/songs/${songId.trim()}/suggestions?limit=$limit');
      final res = await http.get(uri).timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return [];

      final List list = jsonDecode(res.body)['data'] ?? [];
      return list.map((e) => Song.fromSaavnJson(e)).toList();
    } catch (e) {
      debugPrint('SaavnApiService.getSuggestions error: $e');
      return [];
    }
  }

  /// 5. Album Details & Full Tracklist
  /// Endpoint: /api/albums?id={id}
  static Future<Map<String, dynamic>?> getAlbumDetails(String albumId) async {
    if (albumId.trim().isEmpty) return null;

    try {
      final uri = Uri.parse('$baseUrl/api/albums?id=${albumId.trim()}');
      final res = await http.get(uri).timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) return null;

      final data = jsonDecode(res.body)['data'] ?? {};
      final List rawSongs = data['songs'] ?? [];
      final List images = data['image'] as List? ?? [];
      final String cover = images.isNotEmpty ? images.last['url'] : '';

      return {
        'id': data['id'],
        'name': Song.clean(data['name']),
        'year': data['year']?.toString() ?? '',
        'coverUrl': cover,
        'songs': rawSongs.map((e) => Song.fromSaavnJson(e)).toList(),
      };
    } catch (e) {
      debugPrint('SaavnApiService.getAlbumDetails error: $e');
      return null;
    }
  }

  /// Search Artists with full profile metadata
  /// Endpoint: /api/search/artists?query={name}&limit={limit}
  static Future<List<Artist>> searchArtists(String query, {int limit = 5}) async {
    String clean = query.trim();
    if (clean.isEmpty) return [];
    if (clean.toLowerCase() == 'international') {
      clean = 'English Pop';
    }
    try {
      final uri = Uri.parse('$baseUrl/api/search/artists?query=${Uri.encodeComponent(clean)}&limit=$limit');
      final res = await http.get(uri).timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return [];
      final results = jsonDecode(res.body)['data']?['results'] as List? ?? [];
      final List<Artist> artists = [];
      for (final r in results) {
        final id = r['id']?.toString() ?? '';
        final name = Song.clean(r['name']?.toString() ?? '');
        final images = r['image'] as List? ?? [];
        String imgUrl = '';
        if (images.isNotEmpty) {
          imgUrl = images.last['url']?.toString() ?? '';
        }
        if (imgUrl.isEmpty && images.isNotEmpty) {
          imgUrl = images.first['url']?.toString() ?? '';
        }
        if (isDummyPlaceholder(imgUrl)) {
          imgUrl = '';
        }
        final role = r['role']?.toString() ?? 'Artist';
        artists.add(
          Artist(
            id: id,
            name: name,
            imageUrl: imgUrl,
            bio: '$name verified artist channel on EXOTIC MUSIC.',
            language: '',
            artistType: role,
            genre: 'Popular',
            isVerified: true,
          ),
        );
      }
      return artists;
    } catch (e) {
      debugPrint('SaavnApiService.searchArtists error: $e');
      return [];
    }
  }

  /// Search Albums
  /// Endpoint: /api/search/albums?query={name}&limit={limit}
  static Future<List<Map<String, dynamic>>> searchAlbums(String query, {int limit = 10}) async {
    final clean = query.trim();
    if (clean.isEmpty) return [];
    try {
      final uri = Uri.parse('$baseUrl/api/search/albums?query=${Uri.encodeComponent(clean)}&limit=$limit');
      final res = await http.get(uri).timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return [];
      final results = jsonDecode(res.body)['data']?['results'] as List? ?? [];
      final List<Map<String, dynamic>> albums = [];
      for (final a in results) {
        final images = a['image'] as List? ?? [];
        final imgUrl = images.isNotEmpty ? images.last['url']?.toString() ?? '' : '';

        String primaryArtistName = '';
        if (a['artists'] is Map && a['artists']['primary'] is List && (a['artists']['primary'] as List).isNotEmpty) {
          primaryArtistName = (a['artists']['primary'] as List)
              .map((p) => p['name']?.toString() ?? '')
              .where((n) => n.isNotEmpty)
              .join(', ');
        } else if (a['primaryArtists'] != null && a['primaryArtists'].toString().isNotEmpty) {
          primaryArtistName = a['primaryArtists'].toString();
        } else if (a['artist'] != null && a['artist'].toString().isNotEmpty) {
          primaryArtistName = a['artist'].toString();
        }

        albums.add({
          'id': a['id']?.toString() ?? '',
          'title': Song.clean(a['name']?.toString() ?? a['title']?.toString() ?? 'Album'),
          'artist': Song.clean(primaryArtistName.isNotEmpty ? primaryArtistName : clean),
          'coverUrl': imgUrl,
          'year': a['year']?.toString() ?? '2026',
        });
      }
      return albums;
    } catch (e) {
      debugPrint('SaavnApiService.searchAlbums error: $e');
      return [];
    }
  }

  /// Search Artist ID by Name
  /// Endpoint: /api/search/artists?query={name}&limit=1
  static Future<String?> getArtistIdByName(String artistName) async {
    if (artistName.trim().isEmpty) return null;
    try {
      final uri = Uri.parse('$baseUrl/api/search/artists?query=${Uri.encodeComponent(artistName.trim())}&limit=1');
      final res = await http.get(uri).timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return null;
      final results = jsonDecode(res.body)['data']?['results'] as List? ?? [];
      if (results.isNotEmpty) {
        return results.first['id']?.toString();
      }
    } catch (e) {
      debugPrint('SaavnApiService.getArtistIdByName error: $e');
    }
    return null;
  }

  static bool isDummyPlaceholder(String url) {
    if (url.isEmpty) return true;
    final lower = url.toLowerCase();
    return lower.contains('artist-default') ||
        lower.contains('default-music') ||
        lower.contains('default-film') ||
        lower.contains('default_artist');
  }

  static final Map<String, String> _artistPicMemoryCache = {
    'the weeknd': 'https://c.saavncdn.com/artists/The_Weeknd_002_20241003071400_500x500.jpg',
    'taylor swift': 'https://c.saavncdn.com/artists/Taylor_Swift_003_20200226074119_500x500.jpg',
    'drake': 'https://c.saavncdn.com/artists/Drake_006_20260520062317_500x500.jpg',
    'dua lipa': 'https://c.saavncdn.com/artists/Dua_Lipa_004_20231120090922_500x500.jpg',
    'ed sheeran': 'https://c.saavncdn.com/artists/Ed_Sheeran_002_20250625073038_500x500.jpg',
    'justin bieber': 'https://c.saavncdn.com/artists/Justin_Bieber_005_20201127112218_500x500.jpg',
    'ariana grande': 'https://c.saavncdn.com/artists/Ariana_Grande_007_20260616180049_500x500.jpg',
    'billie eilish': 'https://c.saavncdn.com/artists/Billie_Eilish_20190211151539_500x500.jpg',
    'post malone': 'https://c.saavncdn.com/artists/Post_Malone_004_20190911070147_500x500.jpg',
    'bruno mars': 'https://c.saavncdn.com/artists/Bruno_Mars_003_20260324060413_500x500.jpg',
    'coldplay': 'https://c.saavncdn.com/artists/Coldplay_002_20241003070447_500x500.jpg',
    'eminem': 'https://c.saavncdn.com/artists/Eminem_003_20240403152835_500x500.jpg',
    'imagine dragons': 'https://c.saavncdn.com/artists/Imagine_Dragons_002_20200227074955_500x500.jpg',
    'karan aujla': 'https://c.saavncdn.com/artists/Karan_Aujla_005_20260925061936_500x500.jpg',
    'diljit dosanjh': 'https://c.saavncdn.com/artists/Diljit_Dosanjh_005_20231025073054_500x500.jpg',
    'sidhu moose wala': 'https://c.saavncdn.com/artists/Sidhu_Moose_Wala_004_20250617183705_500x500.jpg',
    'shubh': 'https://c.saavncdn.com/artists/Shubh_000_20220921112507_500x500.jpg',
    'ap dhillon': 'https://c.saavncdn.com/artists/AP_Dhillon_004_20251023102150_500x500.jpg',
    'amrit maan': 'https://c.saavncdn.com/artists/Amrit_Maan_004_20260925063200_500x500.jpg',
    'b praak': 'https://c.saavncdn.com/artists/B_Praak_001_20191118112005_500x500.jpg',
    'jassie gill': 'https://c.saavncdn.com/artists/Jassie_Gill_007_20240124121355_500x500.jpg',
    'amrinder gill': 'https://c.saavncdn.com/artists/Amrinder_Gill_500x500.jpg',
    'arijit singh': 'https://c.saavncdn.com/artists/Arijit_Singh_004_20241118063717_500x500.jpg',
    'shreya ghoshal': 'https://c.saavncdn.com/artists/Shreya_Ghoshal_007_20241101074144_500x500.jpg',
    'atif aslam': 'https://c.saavncdn.com/169/Monsoon-Bollywood-Hits-Hindi-2023-20230616161232-500x500.jpg',
    'jubin nautiyal': 'https://c.saavncdn.com/artists/Jubin_Nautiyal_003_20231130204020_500x500.jpg',
    'sonu nigam': 'https://c.saavncdn.com/artists/Sonu_Nigam_003_20260813182013_500x500.jpg',
    'darshan raval': 'https://c.saavncdn.com/artists/Darshan_Raval_006_20250807060352_500x500.jpg',
    'cheema y': 'https://c.saavncdn.com/647/ANYWAY-Punjabi-2023-20260507164257-500x500.jpg',
    'gur sidhu': 'https://c.saavncdn.com/artists/Gur_Sidhu_001_20230314123602_500x500.jpg',
    'arjan dhillon': 'https://c.saavncdn.com/artists/Arjan_Dhillon_001_20260525181943_500x500.jpg',
    'jordan sandhu': 'https://c.saavncdn.com/artists/Jordan_Sandhu_003_20230503073730_500x500.jpg',
    'prem dhillon': 'https://c.saavncdn.com/artists/Prem_Dhillon_006_20261026111951_500x500.jpg',
    'guru randhawa': 'https://c.saavncdn.com/artists/Guru_Randhawa_005_20261026140443_500x500.jpg',
    'yo yo honey singh': 'https://c.saavncdn.com/artists/Yo_Yo_Honey_Singh_004_20260811095253_500x500.jpg',
    'badshah': 'https://c.saavncdn.com/artists/Badshah_006_20241118064015_500x500.jpg',
    'sunanda sharma': 'https://c.saavncdn.com/545/Jaani-Tera-Naa-Punjabi-2017-500x500.jpg',
    'jass manak': 'https://c.saavncdn.com/artists/Jass_Manak_001_20240119064204_500x500.jpg',
    'gippy grewal': 'https://c.saavncdn.com/artists/Gippy_Grewal_004_20191118143844_500x500.jpg',
    'babbu maan': 'https://c.saavncdn.com/artists/Babbu_Maan_002_20241101070625_500x500.jpg',
    'nimrat khaira': 'https://c.saavncdn.com/862/Suit-feat-Mankirt-Aulakh-Punjabi-2017-20220804114705-500x500.jpg',
  };

  static bool hasCuratedArtistPic(String artistName) {
    return _artistPicMemoryCache.containsKey(artistName.trim().toLowerCase());
  }

  static String getCuratedArtistPic(String artistName) {
    return _artistPicMemoryCache[artistName.trim().toLowerCase()] ?? '';
  }

  static List<Map<String, dynamic>> getCuratedAlbumsForArtist(String artistName) {
    return List<Map<String, dynamic>>.from(
      _curatedArtistAlbums[artistName.trim().toLowerCase()] ?? [],
    );
  }

  static final Map<String, List<Map<String, dynamic>>> _curatedArtistAlbums = {
    'guru randhawa': [
      {
        'id': '37466752',
        'title': 'Man Of The Moon',
        'artist': 'Guru Randhawa',
        'coverUrl': 'https://c.saavncdn.com/618/Man-Of-The-Moon-Hindi-2022-20220820180617-500x500.jpg',
        'year': '2022',
      },
      {
        'id': '58065384',
        'title': 'Signature',
        'artist': 'Guru Randhawa',
        'coverUrl': 'https://c.saavncdn.com/730/Guru-Randhawa-Mashup-Hindi-2024-20240916141003-500x500.jpg',
        'year': '2024',
      },
      {
        'id': '11090034',
        'title': 'High Rated Gabru',
        'artist': 'Guru Randhawa',
        'coverUrl': 'https://c.saavncdn.com/344/High-Rated-Gabru-Punjabi-2017-500x500.jpg',
        'year': '2017',
      },
      {
        'id': '11947395',
        'title': 'Lahore',
        'artist': 'Guru Randhawa',
        'coverUrl': 'https://c.saavncdn.com/437/Lahore-Punjabi-2017-20171214-500x500.jpg',
        'year': '2017',
      },
      {
        'id': '13047582',
        'title': 'Made In India',
        'artist': 'Guru Randhawa',
        'coverUrl': 'https://c.saavncdn.com/887/Made-In-India-Punjabi-2018-20180605-500x500.jpg',
        'year': '2018',
      },
      {
        'id': '13491382',
        'title': 'Ishare Tere',
        'artist': 'Guru Randhawa',
        'coverUrl': 'https://c.saavncdn.com/161/Ishare-Tere-Punjabi-2018-20180724123848-500x500.jpg',
        'year': '2018',
      },
      {
        'id': '2404626',
        'title': 'Suit',
        'artist': 'Guru Randhawa',
        'coverUrl': 'https://c.saavncdn.com/129/Suit-Punjabi-2016-500x500.jpg',
        'year': '2016',
      },
      {
        'id': '1234178',
        'title': 'Patola',
        'artist': 'Guru Randhawa',
        'coverUrl': 'https://c.saavncdn.com/397/Patola-Punjabi-2015-500x500.jpg',
        'year': '2015',
      },
      {
        'id': '14106210',
        'title': 'Downtown',
        'artist': 'Guru Randhawa',
        'coverUrl': 'https://c.saavncdn.com/380/Downtown-Punjabi-2018-20220825171155-500x500.jpg',
        'year': '2018',
      },
    ],
    'karan aujla': [
      {
        'id': '51761804',
        'title': 'Street Dreams',
        'artist': 'Karan Aujla, DIVINE',
        'coverUrl': 'https://c.saavncdn.com/505/Street-Dreams-Hindi-2024-20240220085345-500x500.jpg',
        'year': '2024',
      },
      {
        'id': '55544222',
        'title': 'Four Me',
        'artist': 'Karan Aujla',
        'coverUrl': 'https://c.saavncdn.com/374/Four-Me-Punjabi-2024-20240627054614-500x500.jpg',
        'year': '2024',
      },
      {
        'id': 'aujla_making_memories',
        'title': 'Making Memories',
        'artist': 'Karan Aujla, Ikky',
        'coverUrl': 'https://c.saavncdn.com/artists/Karan_Aujla_005_20260925061936_500x500.jpg',
        'year': '2023',
      },
      {
        'id': '69126809',
        'title': 'Way Ahead',
        'artist': 'Karan Aujla',
        'coverUrl': 'https://c.saavncdn.com/447/Way-Ahead-English-2022-20260609204850-500x500.jpg',
        'year': '2022',
      },
      {
        'id': 'aujla_btfu',
        'title': 'B.T.F.U.',
        'artist': 'Karan Aujla',
        'coverUrl': 'https://c.saavncdn.com/612/B-Town-Punjabi-2019-20191004113158-500x500.jpg',
        'year': '2021',
      },
    ],
    'diljit dosanjh': [
      {
        'id': '48438021',
        'title': 'Ghost',
        'artist': 'Diljit Dosanjh',
        'coverUrl': 'https://c.saavncdn.com/276/Ghost-English-2023-20231028142825-500x500.jpg',
        'year': '2023',
      },
      {
        'id': '36357126',
        'title': 'Drive Thru',
        'artist': 'Diljit Dosanjh',
        'coverUrl': 'https://c.saavncdn.com/467/Drive-Thru-Punjabi-2022-20240708054744-500x500.jpg',
        'year': '2022',
      },
      {
        'id': '39787058',
        'title': 'MoonChild Era',
        'artist': 'Diljit Dosanjh',
        'coverUrl': 'https://c.saavncdn.com/209/MoonChild-Era-Punjabi-2021-20240715073449-500x500.jpg',
        'year': '2021',
      },
      {
        'id': '21450963',
        'title': 'G.O.A.T.',
        'artist': 'Diljit Dosanjh',
        'coverUrl': 'https://c.saavncdn.com/597/G-O-A-T-Punjabi-2020-20240708055140-500x500.jpg',
        'year': '2020',
      },
      {
        'id': '14567221',
        'title': 'Roar',
        'artist': 'Diljit Dosanjh',
        'coverUrl': 'https://c.saavncdn.com/052/Roar-Punjabi-2019-20240708054823-500x500.jpg',
        'year': '2019',
      },
    ],
    'sidhu moose wala': [
      {
        'id': '66334863',
        'title': 'No Name',
        'artist': 'Sidhu Moose Wala',
        'coverUrl': 'https://c.saavncdn.com/448/No-Name-Punjabi-2022-20260626154650-500x500.jpg',
        'year': '2022',
      },
      {
        'id': '66335818',
        'title': 'Moosetape',
        'artist': 'Sidhu Moose Wala',
        'coverUrl': 'https://c.saavncdn.com/609/Moosetape-Punjabi-2021-20260626155141-500x500.jpg',
        'year': '2021',
      },
      {
        'id': '66336616',
        'title': 'Snitches Get Stitches',
        'artist': 'Sidhu Moose Wala',
        'coverUrl': 'https://c.saavncdn.com/797/Snitches-Get-Stitches-Punjabi-2020-20260602215345-500x500.jpg',
        'year': '2020',
      },
      {
        'id': '14121586',
        'title': 'PBX 1',
        'artist': 'Sidhu Moose Wala',
        'coverUrl': 'https://c.saavncdn.com/588/Pbx-1-Punjabi-2018-20181018-500x500.jpg',
        'year': '2018',
      },
    ],
    'shubh': [
      {
        'id': '50467064',
        'title': 'Leo',
        'artist': 'Shubh',
        'coverUrl': 'https://c.saavncdn.com/639/Leo-Punjabi-2024-20240103121125-500x500.jpg',
        'year': '2024',
      },
      {
        'id': '45268609',
        'title': 'Still Rollin',
        'artist': 'Shubh',
        'coverUrl': 'https://c.saavncdn.com/704/Still-Rollin-Punjabi-2023-20230512121542-500x500.jpg',
        'year': '2023',
      },
    ],
    'ap dhillon': [
      {
        'id': '40208623',
        'title': 'Two Hearts Never Break The Same',
        'artist': 'AP Dhillon',
        'coverUrl': 'https://c.saavncdn.com/070/Two-Hearts-Never-Break-The-Same-Punjabi-2022-20240704060923-500x500.jpg',
        'year': '2022',
      },
      {
        'id': '30940534',
        'title': 'HIDDEN GEMS',
        'artist': 'AP Dhillon',
        'coverUrl': 'https://c.saavncdn.com/678/HIDDEN-GEMS-Punjabi-2021-20220110194642-500x500.jpg',
        'year': '2021',
      },
    ],
    'yo yo honey singh': [
      {
        'id': '57246869',
        'title': 'GLORY',
        'artist': 'Yo Yo Honey Singh',
        'coverUrl': 'https://c.saavncdn.com/173/GLORY-Hindi-2024-20250117161048-500x500.jpg',
        'year': '2024',
      },
      {
        'id': '52598359',
        'title': 'Honey 3.0',
        'artist': 'Yo Yo Honey Singh',
        'coverUrl': 'https://c.saavncdn.com/465/Honey-3-0-Hindi-2024-20240912230103-500x500.jpg',
        'year': '2024',
      },
      {
        'id': '1195833',
        'title': 'Desi Kalakaar',
        'artist': 'Yo Yo Honey Singh',
        'coverUrl': 'https://c.saavncdn.com/304/Desi-Kalakaar-Hindi-2014-500x500.jpg',
        'year': '2014',
      },
      {
        'id': '1801556',
        'title': 'International Villager',
        'artist': 'Yo Yo Honey Singh',
        'coverUrl': 'https://c.saavncdn.com/025/International-Villager-English-2011-500x500.jpg',
        'year': '2011',
      },
    ],
    'badshah': [
      {
        'id': '52647503',
        'title': 'Ek Tha Raja',
        'artist': 'Badshah',
        'coverUrl': 'https://c.saavncdn.com/406/Ek-Tha-Raja-Hindi-2024-20240318125601-500x500.jpg',
        'year': '2024',
      },
      {
        'id': '42320382',
        'title': '3:00 AM Sessions',
        'artist': 'Badshah',
        'coverUrl': 'https://c.saavncdn.com/424/3-00-AM-Sessions-Hindi-2023-20230427142736-500x500.jpg',
        'year': '2023',
      },
      {
        'id': '13666411',
        'title': 'ONE (Original Never Ends)',
        'artist': 'Badshah',
        'coverUrl': 'https://c.saavncdn.com/155/ONE-Original-Never-Ends-Hindi-2018-20181210071544-500x500.jpg',
        'year': '2018',
      },
    ],
    'arjan dhillon': [
      {
        'id': '51483930',
        'title': 'Chobar',
        'artist': 'Arjan Dhillon',
        'coverUrl': 'https://c.saavncdn.com/876/Chobar-Punjabi-2024-20261008205347-500x500.jpg',
        'year': '2024',
      },
      {
        'id': '46246650',
        'title': 'Saroor',
        'artist': 'Arjan Dhillon',
        'coverUrl': 'https://c.saavncdn.com/710/Saroor-Punjabi-2023-20250325192449-500x500.jpg',
        'year': '2023',
      },
      {
        'id': '39115845',
        'title': 'Jalwa',
        'artist': 'Arjan Dhillon',
        'coverUrl': 'https://c.saavncdn.com/534/Jalwa-Punjabi-2022-20260521160950-500x500.jpg',
        'year': '2022',
      },
    ],
    'amrinder gill': [
      {
        'id': '1419726',
        'title': 'Judaa 2',
        'artist': 'Amrinder Gill',
        'coverUrl': 'https://c.saavncdn.com/829/Judaa-2-English-2014-20251027173154-500x500.jpg',
        'year': '2014',
      },
    ],
    'the weeknd': [
      {
        'id': 'weeknd_hurry_up',
        'title': 'Hurry Up Tomorrow',
        'artist': 'The Weeknd',
        'coverUrl': 'https://c.saavncdn.com/artists/The_Weeknd_002_20241003071400_500x500.jpg',
        'year': '2025',
      },
      {
        'id': 'weeknd_dawn_fm',
        'title': 'Dawn FM',
        'artist': 'The Weeknd',
        'coverUrl': 'https://c.saavncdn.com/artists/The_Weeknd_002_20241003071400_500x500.jpg',
        'year': '2022',
      },
      {
        'id': 'weeknd_after_hours',
        'title': 'After Hours',
        'artist': 'The Weeknd',
        'coverUrl': 'https://c.saavncdn.com/artists/The_Weeknd_002_20241003071400_500x500.jpg',
        'year': '2020',
      },
      {
        'id': 'weeknd_starboy',
        'title': 'Starboy',
        'artist': 'The Weeknd',
        'coverUrl': 'https://c.saavncdn.com/artists/The_Weeknd_002_20241003071400_500x500.jpg',
        'year': '2016',
      },
    ],
    'drake': [
      {
        'id': 'drake_dogs',
        'title': 'For All The Dogs',
        'artist': 'Drake',
        'coverUrl': 'https://c.saavncdn.com/artists/Drake_006_20260520062317_500x500.jpg',
        'year': '2023',
      },
      {
        'id': 'drake_her_loss',
        'title': 'Her Loss',
        'artist': 'Drake, 21 Savage',
        'coverUrl': 'https://c.saavncdn.com/artists/Drake_006_20260520062317_500x500.jpg',
        'year': '2022',
      },
      {
        'id': 'drake_clb',
        'title': 'Certified Lover Boy',
        'artist': 'Drake',
        'coverUrl': 'https://c.saavncdn.com/artists/Drake_006_20260520062317_500x500.jpg',
        'year': '2021',
      },
      {
        'id': 'drake_scorpion',
        'title': 'Scorpion',
        'artist': 'Drake',
        'coverUrl': 'https://c.saavncdn.com/artists/Drake_006_20260520062317_500x500.jpg',
        'year': '2018',
      },
    ],
  };

  /// Universal Clean Artist Albums Fetcher:
  /// Filters out Bollywood/movie multi-composer compilation soundtracks (e.g. Saaho, Hindi Medium)
  /// where the artist is only 1 of 4+ composers or listed under 'Various Artists'.
  /// Retains true artist studio albums, EPs, and solo/primary releases.
  /// Deduplicates and sorts descending by launch year.
  static Future<List<Map<String, dynamic>>> getCleanArtistAlbums(
    String artistName, {
    String? artistId,
    int limit = 20,
  }) async {
    final cleanName = artistName.trim().toLowerCase();
    if (cleanName.isEmpty) return [];

    final Map<String, Map<String, dynamic>> albumMap = {};

    // 1. First inject curated official studio albums if available
    if (_curatedArtistAlbums.containsKey(cleanName)) {
      for (final alb in _curatedArtistAlbums[cleanName]!) {
        final key = (alb['title']?.toString() ?? '').toLowerCase();
        albumMap[key] = Map<String, dynamic>.from(alb);
      }
    }

    // 2. If artistId is available, inspect artist's topAlbums with strict filtering
    if (artistId != null && artistId.isNotEmpty) {
      try {
        final details = await getArtistDetails(artistId);
        final rawAlbums = details?['topAlbums'] as List? ?? [];
        for (final a in rawAlbums) {
          final title = Song.clean(a['name']?.toString() ?? a['title']?.toString() ?? '');
          if (title.isEmpty) continue;
          final titleKey = title.toLowerCase();

          // Extract primary artists list
          List<String> primaryArtistsList = [];
          if (a['artists'] is Map && a['artists']['primary'] is List) {
            primaryArtistsList = (a['artists']['primary'] as List)
                .map((p) => (p['name']?.toString() ?? '').toLowerCase())
                .where((n) => n.isNotEmpty)
                .toList();
          }

          final artistsStr = (a['primaryArtists']?.toString() ??
                  a['artist']?.toString() ??
                  (primaryArtistsList.isNotEmpty ? primaryArtistsList.join(', ') : ''))
              .toLowerCase();

          // Exclude compilation soundtracks and mashups
          if (artistsStr.contains('various artists') ||
              artistsStr.contains('soundtrack') ||
              artistsStr.contains('mashup') ||
              artistsStr.contains('best of')) {
            continue;
          }

          // If artist is NOT credited in primary artists, skip
          if (primaryArtistsList.isNotEmpty) {
            if (!primaryArtistsList.any((n) => n.contains(cleanName) || cleanName.contains(n))) {
              continue;
            }
            // If more than 2 composers, it's a multi-composer movie soundtrack
            if (primaryArtistsList.length > 2) {
              continue;
            }
            // If target artist is not the leading artist when there are multiple
            if (primaryArtistsList.length > 1 && !primaryArtistsList[0].contains(cleanName)) {
              continue;
            }
          } else if (artistsStr.isNotEmpty && !artistsStr.contains(cleanName)) {
            continue;
          }

          final composerCount = artistsStr.split(RegExp(r'[,&/]')).where((s) => s.trim().isNotEmpty).length;
          if (composerCount >= 3) {
            continue;
          }

          final images = a['image'] as List? ?? [];
          final imgUrl = images.isNotEmpty ? images.last['url']?.toString() ?? '' : '';

          if (!albumMap.containsKey(titleKey)) {
            albumMap[titleKey] = {
              'id': a['id']?.toString() ?? '',
              'title': title,
              'artist': Song.clean(a['primaryArtists']?.toString() ?? a['artist']?.toString() ?? artistName),
              'coverUrl': imgUrl,
              'year': a['year']?.toString() ?? '',
            };
          }
        }
      } catch (e) {
        debugPrint('getCleanArtistAlbums topAlbums error: $e');
      }
    }

    // 3. Augment / Fallback via searchAlbums for this artist
    try {
      final searched = await searchAlbums(artistName, limit: 25);
      for (final a in searched) {
        final title = (a['title']?.toString() ?? '').trim();
        if (title.isEmpty) continue;
        final titleKey = title.toLowerCase();

        final artistsStr = (a['artist']?.toString() ?? '').toLowerCase();

        // Exclude compilations & soundtracks
        if (artistsStr.contains('various artists') ||
            artistsStr.contains('soundtrack') ||
            artistsStr.contains('mashup') ||
            artistsStr.contains('best of')) {
          continue;
        }

        // If artist string is specified and does NOT contain artist's name, skip
        if (artistsStr.isNotEmpty && !artistsStr.contains(cleanName)) {
          continue;
        }

        // Check composer count
        final composerCount = artistsStr.split(RegExp(r'[,&/]')).where((s) => s.trim().isNotEmpty).length;
        if (composerCount >= 3) {
          continue;
        }

        if (!albumMap.containsKey(titleKey)) {
          albumMap[titleKey] = a;
        }
      }
    } catch (e) {
      debugPrint('getCleanArtistAlbums searchAlbums error: $e');
    }

    final result = albumMap.values.toList();

    // Sort descending by launch year (newest first)
    result.sort((a, b) {
      final yearA = int.tryParse(a['year']?.toString() ?? '') ?? 0;
      final yearB = int.tryParse(b['year']?.toString() ?? '') ?? 0;
      return yearB.compareTo(yearA);
    });

    if (result.length > limit) {
      return result.sublist(0, limit);
    }
    return result;
  }

  /// Get Official High-Resolution 500x500 Artist Portrait
  static Future<String> getArtistProfilePic(String artistName) async {
    final clean = artistName.trim();
    if (clean.isEmpty) return '';
    final key = clean.toLowerCase();
    if (_artistPicMemoryCache.containsKey(key)) {
      return _artistPicMemoryCache[key]!;
    }

    try {
      final uri = Uri.parse('$baseUrl/api/search/artists?query=${Uri.encodeComponent(clean)}&limit=1');
      final res = await http.get(uri).timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        final results = jsonDecode(res.body)['data']?['results'] as List? ?? [];
        if (results.isNotEmpty) {
          final images = results.first['image'] as List? ?? [];
          if (images.isNotEmpty) {
            final url = images.last['url']?.toString() ?? '';
            if (url.isNotEmpty && url.startsWith('http') && !isDummyPlaceholder(url)) {
              _artistPicMemoryCache[key] = url;
              return url;
            }
          }
        }
      }
    } catch (e) {
      debugPrint('SaavnApiService.getArtistProfilePic error: $e');
    }
    return '';
  }

  /// 6. Artist Profile Details, Top Songs, Albums & Similar Artists
  /// Endpoint: /api/artists/{id}?songCount=20&albumCount=10
  static Future<Map<String, dynamic>?> getArtistDetails(String artistId) async {
    if (artistId.trim().isEmpty) return null;

    try {
      final uri = Uri.parse('$baseUrl/api/artists/${artistId.trim()}?songCount=25&albumCount=10');
      final res = await http.get(uri).timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) return null;

      final data = jsonDecode(res.body)['data'] ?? {};
      final List rawTopSongs = data['topSongs'] ?? [];
      final List rawSingles = data['singles'] ?? [];
      final List images = data['image'] as List? ?? [];
      final String image = images.isNotEmpty ? images.last['url'] : '';

      String bioText = '';
      if (data['bio'] is List && (data['bio'] as List).isNotEmpty) {
        bioText = (data['bio'] as List).first?['text']?.toString() ?? '';
      } else if (data['bio'] != null) {
        bioText = data['bio'].toString();
      }

      return {
        'id': data['id'],
        'name': Song.clean(data['name']),
        'imageUrl': image,
        'followerCount': data['followerCount'] ?? 0,
        'isVerified': data['isVerified'] ?? true,
        'bio': bioText,
        'topSongs': rawTopSongs.map((e) => Song.fromSaavnJson(e)).toList(),
        'singles': rawSingles.map((e) => Song.fromSaavnJson(e)).toList(),
        'topAlbums': data['topAlbums'] ?? [],
        'similarArtists': data['similarArtists'] ?? [],
      };
    } catch (e) {
      debugPrint('SaavnApiService.getArtistDetails error: $e');
      return null;
    }
  }

  /// 7. Search Playlists (For Home Screen Feed & Trending Charts)
  /// Endpoint: /api/search/playlists?query={query}&limit={limit}
  static Future<List<Playlist>> searchPlaylists(String query, {int limit = 10}) async {
    try {
      final uri = Uri.parse('$baseUrl/api/search/playlists?query=${Uri.encodeComponent(query)}&limit=$limit');
      final res = await http.get(uri).timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return [];
      final List results = jsonDecode(res.body)['data']?['results'] ?? [];
      return results.map((e) => Playlist.fromSaavnJson(e)).toList();
    } catch (e) {
      debugPrint('SaavnApiService.searchPlaylists error: $e');
      return [];
    }
  }

  /// 8. Get Playlist Songs (Directly Playable with 320kbps Streams)
  /// Endpoint: /api/playlists?id={id}&page=0&limit={limit}
  static Future<List<Song>> getPlaylistSongs(String playlistId, {int limit = 50}) async {
    if (playlistId.trim().isEmpty) return [];

    try {
      final uri = Uri.parse('$baseUrl/api/playlists?id=${playlistId.trim()}&page=0&limit=$limit');
      final res = await http.get(uri).timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) return [];

      final List rawSongs = jsonDecode(res.body)['data']?['songs'] ?? [];
      return rawSongs.map((e) => Song.fromSaavnJson(e)).toList();
    } catch (e) {
      debugPrint('SaavnApiService.getPlaylistSongs error: $e');
      return [];
    }
  }

  /// 8B. Get Famous Verified Songs for a Language (From Official Top Playlists)
  static Future<List<Song>> getFamousSongsForLanguage(String language, {int limit = 15}) async {
    final cleanLang = language.trim();
    final Map<String, String> playlistQueries = {
      'Punjabi': 'Punjabi Superhits',
      'Hindi': 'Hindi Superhits',
      'International': 'English Global Hits',
      'English': 'English Global Hits',
      'Telugu': 'Telugu Superhits',
      'Tamil': 'Tamil Superhits',
      'Malayalam': 'Malayalam Hits',
      'Marathi': 'Marathi Hits',
      'Gujarati': 'Gujarati Hits',
      'Bengali': 'Bengali Hits',
      'Kannada': 'Kannada Hits',
      'Haryanvi': 'Haryanvi Hits',
      'Bhojpuri': 'Bhojpuri Hits',
    };

    final query = playlistQueries[cleanLang] ?? '$cleanLang Superhits';

    try {
      final playlists = await searchPlaylists(query, limit: 3);
      if (playlists.isNotEmpty) {
        final songs = await getPlaylistSongs(playlists.first.id, limit: limit);
        if (songs.isNotEmpty) return songs;
      }
      return await searchSongs('$cleanLang Hits', limit: limit);
    } catch (e) {
      debugPrint('Error getting famous songs for $cleanLang: $e');
      return await searchSongs(cleanLang, limit: limit);
    }
  }

  static final Map<String, List<LyricLine>> _lyricsMemoryCache = {};

  /// 9. Real-Time Synced Lyrics Engine (Parallel LRCLIB + JioSaavn with Fast Cache)
  static Future<List<LyricLine>> fetchRealtimeLyrics(
    String rawTitle,
    String rawArtist, {
    int durationSeconds = 0,
    String? songId,
  }) async {
    final cacheKey = '${songId ?? ""}_${rawTitle.toLowerCase()}_${rawArtist.toLowerCase()}';
    if (_lyricsMemoryCache.containsKey(cacheKey)) {
      return _lyricsMemoryCache[cacheKey]!;
    }

    // Clean title and artist from suffixes like (From "Film"), [Official Video], etc.
    String title = Song.clean(rawTitle)
        .replaceAll(RegExp(r'\(.*?(from|feat|ft|official|video|audio|remix|version|deluxe|soundtrack).*?\)', caseSensitive: false), '')
        .replaceAll(RegExp(r'\[.*?\]'), '')
        .replaceAll(RegExp(r'\s*-\s*Single'), '')
        .replaceAll(RegExp(r'\s*-\s*EP'), '')
        .trim();
    if (title.isEmpty) title = rawTitle.trim();

    String artist = Song.clean(rawArtist).split(',').first.trim();
    if (artist.isEmpty) artist = rawArtist.trim();

    // Fast Parallel Execution: LRCLIB and JioSaavn at the same time (3.5s timeout)
    final lrclibFuture = () async {
      try {
        final queryParam = durationSeconds > 0 ? '&duration=$durationSeconds' : '';
        final lrcUrl = 'https://lrclib.net/api/get?track_name=${Uri.encodeComponent(title)}&artist_name=${Uri.encodeComponent(artist)}$queryParam';
        final res = await http.get(Uri.parse(lrcUrl)).timeout(const Duration(milliseconds: 3500));
        if (res.statusCode == 200) {
          final data = jsonDecode(res.body);
          final String? synced = data['syncedLyrics'];
          final String? plain = data['plainLyrics'];
          if (synced != null && synced.isNotEmpty) {
            final parsed = _parseLrc(synced);
            if (parsed.isNotEmpty) return parsed;
          }
          if (plain != null && plain.isNotEmpty) {
            final parsed = _parsePlain(plain, durationSeconds);
            if (parsed.isNotEmpty) return parsed;
          }
        }
      } catch (_) {}

      // Fallback search on LRCLIB
      try {
        final searchUrl = 'https://lrclib.net/api/search?q=${Uri.encodeComponent("$title $artist")}';
        final res = await http.get(Uri.parse(searchUrl)).timeout(const Duration(milliseconds: 3500));
        if (res.statusCode == 200) {
          final List searchList = jsonDecode(res.body) as List? ?? [];
          if (searchList.isNotEmpty) {
            final first = searchList.first;
            final String? synced = first['syncedLyrics'];
            final String? plain = first['plainLyrics'];
            if (synced != null && synced.isNotEmpty) {
              final parsed = _parseLrc(synced);
              if (parsed.isNotEmpty) return parsed;
            }
            if (plain != null && plain.isNotEmpty) {
              final parsed = _parsePlain(plain, durationSeconds);
              if (parsed.isNotEmpty) return parsed;
            }
          }
        }
      } catch (_) {}
      return <LyricLine>[];
    }();

    final saavnFuture = () async {
      if (songId != null && songId.isNotEmpty) {
        try {
          final saavnLrcUrl = 'https://www.jiosaavn.com/api.php?__call=lyrics.getLyrics&ctx=web6dot0&api_version=4&_format=json&_marker=0&lyrics_id=${songId.trim()}';
          final saavnRes = await http.get(Uri.parse(saavnLrcUrl)).timeout(const Duration(milliseconds: 3500));
          if (saavnRes.statusCode == 200) {
            final data = jsonDecode(saavnRes.body);
            final String? lyricsHtml = data['lyrics'];
            if (lyricsHtml != null && lyricsHtml.isNotEmpty) {
              final plain = lyricsHtml.replaceAll('<br/>', '\n').replaceAll('<br>', '\n');
              final parsed = _parsePlain(plain, durationSeconds);
              if (parsed.isNotEmpty) return parsed;
            }
          }
        } catch (_) {}
      }
      return <LyricLine>[];
    }();

    try {
      final results = await Future.wait([lrclibFuture, saavnFuture]);
      final lrclibLyrics = results[0];
      final saavnLyrics = results[1];

      if (lrclibLyrics.isNotEmpty) {
        _lyricsMemoryCache[cacheKey] = lrclibLyrics;
        return lrclibLyrics;
      }
      if (saavnLyrics.isNotEmpty) {
        _lyricsMemoryCache[cacheKey] = saavnLyrics;
        return saavnLyrics;
      }
    } catch (e) {
      debugPrint('Error loading realtime lyrics: $e');
    }

    return [];
  }

  static List<LyricLine> _parseLrc(String lrcContent) {
    final List<LyricLine> result = [];
    final lines = lrcContent.split('\n');
    final regex = RegExp(r'\[(\d+):(\d+(?:\.\d+)?)\](.*)');

    for (final line in lines) {
      final match = regex.firstMatch(line.trim());
      if (match != null) {
        final min = int.tryParse(match.group(1) ?? '0') ?? 0;
        final sec = double.tryParse(match.group(2) ?? '0.0') ?? 0.0;
        final text = Song.clean(match.group(3) ?? '').trim();
        if (text.isNotEmpty) {
          final ms = ((min * 60 + sec) * 1000).toInt();
          result.add(LyricLine(timestamp: Duration(milliseconds: ms), text: text));
        }
      }
    }
    return result;
  }

  static List<LyricLine> _parsePlain(String plainText, int durationSeconds) {
    final List<LyricLine> result = [];
    final lines = plainText
        .split('\n')
        .map((l) => Song.clean(l).trim())
        .where((l) => l.isNotEmpty)
        .toList();

    if (lines.isEmpty) return [];

    final totalDurationMs = (durationSeconds > 0 ? durationSeconds : 180) * 1000;
    final intervalMs = (totalDurationMs / lines.length).toInt();

    for (int i = 0; i < lines.length; i++) {
      result.add(LyricLine(
        timestamp: Duration(milliseconds: i * intervalMs),
        text: lines[i],
      ));
    }
    return result;
  }
}
