import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/song_model.dart';
import '../data/music_data.dart';
import '../services/drive_engine_service.dart';
import '../services/saavn_api_service.dart';
import '../services/notification_service.dart';

enum LoopState { off, loopAll, loopOne }

class AudioPlayerProvider with ChangeNotifier {
  static const MethodChannel _audioFxChannel = MethodChannel('com.global.exotic/audio_fx');
  final AudioPlayer _audioPlayer = AudioPlayer();

  void Function(Song song)? onSongPlayed;

  List<Song> _playlist = [];
  int _currentIndex = -1;
  bool _isPlaying = false;
  bool _isLoading = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;

  bool _isShuffle = false;
  LoopState _loopState = LoopState.loopAll;

  // Equalizer settings
  String _currentEqPreset = 'Exotic Bass';
  final List<double> _eqBands = [4.0, 6.0, 2.0, -1.0, 3.0]; // 5-band gain in dB (-12 to +12)

  // Animated visualizer spectrum values (for UI visualizers)
  List<double> _spectrumBars = [0.2, 0.4, 0.7, 0.5, 0.9, 0.3, 0.6, 0.8, 0.4];
  Timer? _spectrumTimer;

  // Real-Time Synced Lyrics
  List<LyricLine> _currentLyrics = [];
  bool _isLoadingLyrics = false;
  final Set<String> _playedSongIds = {};

  // Getters
  List<Song> get playlist => _playlist;
  int get currentIndex => _currentIndex;
  Song? get currentSong => (_currentIndex >= 0 && _currentIndex < _playlist.length) ? _playlist[_currentIndex] : null;
  bool get isPlaying => _isPlaying;
  bool get isLoading => _isLoading;
  Duration get position => _position;
  Duration get duration => _duration;
  bool get isShuffle => _isShuffle;
  LoopState get loopState => _loopState;
  String get currentEqPreset => _currentEqPreset;
  List<double> get eqBands => _eqBands;
  List<double> get spectrumBars => _spectrumBars;
  List<LyricLine> get currentLyrics => _currentLyrics;
  bool get isLoadingLyrics => _isLoadingLyrics;

  AudioPlayerProvider() {
    _initListeners();
    NotificationService.initialize(
      onPrevious: () => playPrevious(),
      onPlayPause: () => togglePlayPause(),
      onPauseOnly: () => pause(),
      onNext: () => playNext(),
      onSeek: (posMs) => seek(Duration(milliseconds: posMs)),
    );
    _applyNativeEq();
  }

  void _initListeners() {
    _audioPlayer.onPlayerStateChanged.listen((state) {
      _isPlaying = (state == PlayerState.playing);
      if (state == PlayerState.playing || state == PlayerState.paused) {
        _isLoading = false;
      }
      if (_isPlaying) {
        _startSpectrumAnimation();
        NotificationService.onPlaybackResumed();
        if (currentSong != null) {
          NotificationService.showPlaybackNotification(
            song: currentSong!,
            isPlaying: true,
            durationMs: _duration.inMilliseconds > 0 ? _duration.inMilliseconds : currentSong!.duration.inMilliseconds,
            positionMs: _position.inMilliseconds,
          );
        }
      } else {
        _stopSpectrumAnimation();
        NotificationService.onPlaybackPausedOrStopped(currentSong);
        if (currentSong != null) {
          NotificationService.showPlaybackNotification(
            song: currentSong!,
            isPlaying: false,
            durationMs: _duration.inMilliseconds > 0 ? _duration.inMilliseconds : currentSong!.duration.inMilliseconds,
            positionMs: _position.inMilliseconds,
          );
        }
      }
      notifyListeners();
    });

    _audioPlayer.onPositionChanged.listen((pos) {
      _position = pos;
      notifyListeners();
    });

    _audioPlayer.onDurationChanged.listen((dur) {
      _duration = dur;
      notifyListeners();
    });

    _audioPlayer.onPlayerComplete.listen((_) {
      _handleTrackCompletion();
    });
  }

  void _startSpectrumAnimation() {
    _spectrumTimer?.cancel();
    _spectrumTimer = Timer.periodic(const Duration(milliseconds: 120), (timer) {
      if (!_isPlaying) return;
      final random = Random();
      _spectrumBars = List.generate(9, (index) => 0.15 + random.nextDouble() * 0.85);
      notifyListeners();
    });
  }

  void _stopSpectrumAnimation() {
    _spectrumTimer?.cancel();
    _spectrumBars = List.filled(9, 0.1);
    notifyListeners();
  }

  Future<Song> _resolveSongStream(Song song) async {
    Song playableSong = song;

    // If local song or already has valid direct audio URL (CDN or local file), return immediately
    if (playableSong.id.startsWith('local_') ||
        playableSong.audioUrl.startsWith('content://') ||
        playableSong.audioUrl.startsWith('file://') ||
        playableSong.audioUrl.startsWith('/') ||
        (playableSong.audioUrl.isNotEmpty &&
            !playableSong.audioUrl.startsWith('yt_') &&
            playableSong.audioUrl.startsWith('http'))) {
      return playableSong;
    }

    // 1. Resolve via JioSaavn Song ID
    if (playableSong.id.isNotEmpty && !playableSong.id.startsWith('yt_')) {
      try {
        final full = await SaavnApiService.getSongById(playableSong.id);
        if (full != null && full.audioUrl.isNotEmpty) {
          return full.copyWith(isLiked: playableSong.isLiked);
        }
      } catch (e) {
        debugPrint('Error resolving JioSaavn song stream by ID: $e');
      }
    }

    // 2. Resolve via JioSaavn Search by title + artist
    try {
      final searchKey = '${playableSong.title} ${playableSong.artist}'.trim();
      if (searchKey.isNotEmpty) {
        final searchResults = await SaavnApiService.searchSongs(searchKey, limit: 5);
        for (final s in searchResults) {
          if (s.audioUrl.isNotEmpty && s.audioUrl.startsWith('http')) {
            return playableSong.copyWith(
              audioUrl: s.audioUrl,
              coverUrl: playableSong.coverUrl.isEmpty ? s.coverUrl : playableSong.coverUrl,
              duration: s.duration,
              album: playableSong.album.isEmpty ? s.album : playableSong.album,
            );
          }
        }
      }
    } catch (e) {
      debugPrint('Error searching JioSaavn stream fallback: $e');
    }

    return playableSong;
  }

  /// Plays a song at a specific index in the current queue
  Future<void> playAtIndex(int index) async {
    if (index < 0 || index >= _playlist.length) return;

    _currentIndex = index;
    _isLoading = true;
    notifyListeners();

    final songToPlay = _playlist[index];
    final playableSong = await _resolveSongStream(songToPlay);

    if (index < _playlist.length) {
      _playlist[index] = playableSong;
    }
    _playedSongIds.add(playableSong.id);

    try {
      onSongPlayed?.call(playableSong);
      _saveToRecentPrefs(playableSong);
    } catch (e) {
      debugPrint('Error triggering recent song callback: $e');
    }

    _fetchLyricsForSong(playableSong);
    _prefetchSuggestionsIfNeeded(playableSong);
    await _startAudio(playableSong.audioUrl);
  }

  Future<void> _saveToRecentPrefs(Song song) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final recentJson = prefs.getStringList('recent_songs_full_json') ?? [];
      final List<Song> list = recentJson.map((str) {
        try {
          return Song.fromJson(jsonDecode(str));
        } catch (_) {
          return null;
        }
      }).whereType<Song>().toList();

      list.removeWhere((s) =>
          s.id == song.id ||
          (s.title.toLowerCase() == song.title.toLowerCase() &&
              s.artist.toLowerCase() == song.artist.toLowerCase()));
      list.insert(0, song);
      if (list.length > 30) {
        list.removeRange(30, list.length);
      }
      await prefs.setStringList('recent_song_ids', list.map((s) => s.id).toList());
      await prefs.setStringList('recent_songs_full_json', list.map((s) => jsonEncode(s.toJson())).toList());
    } catch (e) {
      debugPrint('Error saving recent song to prefs: $e');
    }
  }

  Future<void> playSong(Song song, {List<Song>? contextPlaylist}) async {
    if (contextPlaylist != null && contextPlaylist.isNotEmpty) {
      _playlist = List.from(contextPlaylist);
    }

    int index = _playlist.indexWhere((s) =>
        s.id == song.id ||
        (s.title.toLowerCase() == song.title.toLowerCase() &&
            s.artist.toLowerCase() == song.artist.toLowerCase()));

    if (index == -1) {
      _playlist.insert(0, song);
      index = 0;
    }

    await playAtIndex(index);
  }

  Future<void> playPlaylist(List<Song> songs, {int initialIndex = 0}) async {
    if (songs.isEmpty) return;
    _playlist = List.from(songs);
    final idx = initialIndex.clamp(0, _playlist.length - 1);
    await playAtIndex(idx);
  }

  void _fetchLyricsForSong(Song song) async {
    _currentLyrics = [];
    _isLoadingLyrics = true;
    notifyListeners();

    try {
      final lyrics = await SaavnApiService.fetchRealtimeLyrics(
        song.title,
        song.artist,
        durationSeconds: song.duration.inSeconds,
        songId: song.id,
      );
      if (currentSong?.id == song.id) {
        _currentLyrics = lyrics;
        _isLoadingLyrics = false;
        notifyListeners();
      }
    } catch (e) {
      if (currentSong?.id == song.id) {
        _isLoadingLyrics = false;
        notifyListeners();
      }
    }
  }

  Future<void> _prefetchSuggestionsIfNeeded(Song song) async {
    final remaining = _playlist.length - 1 - _currentIndex;
    if (remaining <= 3) {
      try {
        final suggestions = await SaavnApiService.getSuggestions(song.id, limit: 12);
        final fresh = suggestions.where((s) => !_playedSongIds.contains(s.id) && !_playlist.any((p) => p.id == s.id)).toList();
        if (fresh.isNotEmpty) {
          _playlist.addAll(fresh);
          notifyListeners();
        } else {
          final artistSongs = await SaavnApiService.searchSongs(song.artist, limit: 10);
          final freshArtist = artistSongs.where((s) => !_playedSongIds.contains(s.id) && !_playlist.any((p) => p.id == s.id)).toList();
          if (freshArtist.isNotEmpty) {
            _playlist.addAll(freshArtist);
            notifyListeners();
          }
        }
      } catch (e) {
        debugPrint('Prefetch suggestions error: $e');
      }
    }
  }

  Future<void> _startAudio(String url) async {
    _isLoading = true;
    _position = Duration.zero;
    _duration = currentSong?.duration ?? const Duration(minutes: 3, seconds: 30);
    _isPlaying = true;
    notifyListeners();

    // Auto-dismiss loading spinner after 3.5s max so it NEVER hangs indefinitely
    Timer? loadingTimeoutTimer;
    loadingTimeoutTimer = Timer(const Duration(milliseconds: 3500), () {
      if (_isLoading) {
        _isLoading = false;
        notifyListeners();
      }
    });

    try {
      String playUrl = url.trim();

      // 1. Local Device File / Content URI Playback
      if (currentSong?.id.startsWith('local_') == true ||
          playUrl.startsWith('/') ||
          playUrl.startsWith('file://') ||
          playUrl.startsWith('content://')) {
        final cleanPath = playUrl.replaceFirst('file://', '');
        final localId = currentSong?.id.replaceFirst('local_', '') ?? '';
        final contentUri = localId.isNotEmpty ? 'content://media/external/audio/media/$localId' : '';

        final List<Source> sourcesToTry = [];
        if (playUrl.startsWith('content://')) {
          sourcesToTry.add(UrlSource(playUrl));
          sourcesToTry.add(DeviceFileSource(playUrl));
        }
        if (contentUri.isNotEmpty && contentUri != playUrl) {
          sourcesToTry.add(UrlSource(contentUri));
          sourcesToTry.add(DeviceFileSource(contentUri));
        }
        if (cleanPath.startsWith('/')) {
          sourcesToTry.add(DeviceFileSource(cleanPath));
          sourcesToTry.add(UrlSource(cleanPath));
        }

        for (final src in sourcesToTry) {
          try {
            await _audioPlayer.stop();
            await _audioPlayer.play(src);
            loadingTimeoutTimer?.cancel();
            _isLoading = false;
            _isPlaying = true;
            _startSpectrumAnimation();
            notifyListeners();
            debugPrint("Successfully started playing local track: $src");
            return;
          } catch (e) {
            debugPrint('Local device audio error with ($src): $e');
          }
        }
      }

      // 2. Network Playback via Candidate URLs
      bool success = false;
      final candidates = DriveEngineService.getStreamUrlCandidates(playUrl);

      for (final candidateUrl in candidates) {
        if (candidateUrl.trim().isEmpty) continue;
        try {
          await _audioPlayer.stop();
          await _audioPlayer.play(UrlSource(candidateUrl));
          success = true;
          loadingTimeoutTimer?.cancel();
          _isLoading = false;
          _isPlaying = true;
          _startSpectrumAnimation();
          notifyListeners();
          debugPrint("Successfully started playing audio stream: $candidateUrl");
          break;
        } catch (e) {
          debugPrint("Candidate playback error ($candidateUrl): $e");
        }
      }

      // 3. Fallback: Re-query JioSaavn API directly for playable stream if candidates failed
      if (!success && currentSong != null) {
        try {
          final searchKey = '${currentSong!.title} ${currentSong!.artist}'.trim();
          final saavnRecover = await SaavnApiService.searchSongs(searchKey, limit: 3);
          for (final track in saavnRecover) {
            if (track.audioUrl.isNotEmpty && track.audioUrl.startsWith('http')) {
              await _audioPlayer.stop();
              await _audioPlayer.play(UrlSource(track.audioUrl));
              success = true;
              loadingTimeoutTimer?.cancel();
              _isLoading = false;
              _isPlaying = true;
              _startSpectrumAnimation();
              notifyListeners();
              debugPrint("Successfully recovered with JioSaavn API stream: ${track.audioUrl}");
              break;
            }
          }
        } catch (err) {
          debugPrint("JioSaavn stream recovery error: $err");
        }
      }
    } finally {
      loadingTimeoutTimer?.cancel();
      _isLoading = false;
      _isPlaying = true;
      _startSpectrumAnimation();
      notifyListeners();
    }
  }

  Future<void> togglePlayPause() async {
    if (currentSong == null && _playlist.isNotEmpty) {
      await playAtIndex(0);
      return;
    }

    if (_isPlaying) {
      await _audioPlayer.pause();
    } else {
      await _audioPlayer.resume();
    }
  }

  Future<void> pause() async {
    if (_isPlaying) {
      await _audioPlayer.pause();
    }
  }

  Future<void> seek(Duration newPosition) async {
    _position = newPosition;
    notifyListeners();
    await _audioPlayer.seek(newPosition);
  }

  Future<void> playNext() async {
    if (_playlist.isEmpty) return;

    int nextIdx;
    if (_isShuffle) {
      final random = Random();
      nextIdx = random.nextInt(_playlist.length);
      if (_playlist.length > 1 && nextIdx == _currentIndex) {
        nextIdx = (nextIdx + 1) % _playlist.length;
      }
    } else {
      if (_currentIndex < _playlist.length - 1) {
        nextIdx = _currentIndex + 1;
      } else if (_loopState == LoopState.loopAll) {
        nextIdx = 0;
      } else {
        await _audioPlayer.stop();
        _isPlaying = false;
        notifyListeners();
        return;
      }
    }

    await playAtIndex(nextIdx);
  }

  Future<void> playPrevious() async {
    if (_playlist.isEmpty) return;

    if (_position.inSeconds > 4) {
      await seek(Duration.zero);
      return;
    }

    int prevIdx;
    if (_currentIndex > 0) {
      prevIdx = _currentIndex - 1;
    } else {
      prevIdx = _playlist.length - 1;
    }

    await playAtIndex(prevIdx);
  }

  void toggleShuffle() {
    _isShuffle = !_isShuffle;
    notifyListeners();
  }

  void setPlaybackMode({required bool isShuffle, required LoopState loopState}) {
    _isShuffle = isShuffle;
    _loopState = loopState;
    notifyListeners();
  }

  void toggleLoop() {
    if (_loopState == LoopState.off) {
      _loopState = LoopState.loopAll;
    } else if (_loopState == LoopState.loopAll) {
      _loopState = LoopState.loopOne;
    } else {
      _loopState = LoopState.off;
    }
    notifyListeners();
  }

  void _handleTrackCompletion() async {
    if (_loopState == LoopState.loopOne && currentSong != null) {
      await seek(Duration.zero);
      await _audioPlayer.resume();
    } else {
      if (currentSong != null) {
        _prefetchSuggestionsIfNeeded(currentSong!);
      }
      playNext();
    }
  }

  void setEqPreset(String presetName) {
    _currentEqPreset = presetName;
    switch (presetName) {
      case 'Exotic Bass':
        _eqBands[0] = 8.0;
        _eqBands[1] = 5.0;
        _eqBands[2] = 1.0;
        _eqBands[3] = 0.0;
        _eqBands[4] = 3.0;
        break;
      case 'Pop Energy':
        _eqBands[0] = 3.0;
        _eqBands[1] = 4.0;
        _eqBands[2] = 6.0;
        _eqBands[3] = 2.0;
        _eqBands[4] = 4.0;
        break;
      case 'Rock Synth':
        _eqBands[0] = 6.0;
        _eqBands[1] = 2.0;
        _eqBands[2] = -1.0;
        _eqBands[3] = 4.0;
        _eqBands[4] = 7.0;
        break;
      case 'Vocal Warmth':
        _eqBands[0] = 1.0;
        _eqBands[1] = 3.0;
        _eqBands[2] = 6.0;
        _eqBands[3] = 4.0;
        _eqBands[4] = 1.0;
        break;
      case 'Flat':
      default:
        for (int i = 0; i < 5; i++) {
          _eqBands[i] = 0.0;
        }
    }
    _applyNativeEq();
    notifyListeners();
  }

  void updateEqBand(int index, double gainDb) {
    if (index >= 0 && index < _eqBands.length) {
      _eqBands[index] = gainDb;
      _currentEqPreset = 'Custom';
      _applyNativeEqBand(index, gainDb);
      notifyListeners();
    }
  }

  Future<void> _applyNativeEq() async {
    try {
      for (int i = 0; i < _eqBands.length; i++) {
        final levelMillibels = (_eqBands[i] * 100).toInt();
        await _audioFxChannel.invokeMethod('setBandLevel', {
          'band': i,
          'level': levelMillibels,
        });
      }
      int bassStrength = 0;
      if (_currentEqPreset == 'Exotic Bass') {
        bassStrength = 800;
      } else if (_currentEqPreset == 'Pop Energy' || _currentEqPreset == 'Rock Synth') {
        bassStrength = 400;
      }
      await _audioFxChannel.invokeMethod('setBassBoost', {
        'strength': bassStrength,
      });
    } catch (_) {}
  }

  Future<void> _applyNativeEqBand(int band, double gainDb) async {
    try {
      await _audioFxChannel.invokeMethod('setBandLevel', {
        'band': band,
        'level': (gainDb * 100).toInt(),
      });
    } catch (_) {}
  }

  void removeFromQueue(int index) {
    if (index >= 0 && index < _playlist.length) {
      _playlist.removeAt(index);
      if (index < _currentIndex) {
        _currentIndex--;
      } else if (index == _currentIndex) {
        if (_playlist.isNotEmpty) {
          final nextPlayIdx = _currentIndex % _playlist.length;
          playAtIndex(nextPlayIdx);
        } else {
          _currentIndex = -1;
          _audioPlayer.stop();
          _isPlaying = false;
        }
      }
      notifyListeners();
    }
  }

  void reorderQueue(int oldIndex, int newIndex) {
    if (newIndex > oldIndex) newIndex -= 1;
    final song = _playlist.removeAt(oldIndex);
    _playlist.insert(newIndex, song);

    if (_currentIndex == oldIndex) {
      _currentIndex = newIndex;
    } else if (oldIndex < _currentIndex && newIndex >= _currentIndex) {
      _currentIndex--;
    } else if (oldIndex > _currentIndex && newIndex <= _currentIndex) {
      _currentIndex++;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _spectrumTimer?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }
}
