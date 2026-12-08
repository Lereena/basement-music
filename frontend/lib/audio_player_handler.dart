import 'dart:math';

import 'package:audio_service/audio_service.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:basement_music/app_config.dart';
import 'package:basement_music/models/playlist.dart';
import 'package:basement_music/models/track.dart';
import 'package:basement_music/repositories/repositories.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

final _random = Random();

class AudioPlayerHandler extends BaseAudioHandler {
  final AppConfig appConfig;
  final SettingsRepository settingsRepository;
  final ConnectivityStatusRepository connectivityStatusRepository;
  final CacheRepository cacheRepository;

  AudioPlayerHandler({
    required this.appConfig,
    required this.settingsRepository,
    required this.connectivityStatusRepository,
    required this.cacheRepository,
  });

  final _audioPlayer = AudioPlayer()
    ..setAudioContext(
      AudioContext(
        iOS: AudioContextIOS(category: AVAudioSessionCategory.playback, options: {}),
        android: AudioContextAndroid(
          isSpeakerphoneOn: false,
          stayAwake: true,
          contentType: AndroidContentType.music,
          usageType: AndroidUsageType.media,
          audioFocus: AndroidAudioFocus.gain,
        ),
      ),
    );

  Stream<void> get onPlayerComplete => _audioPlayer.onPlayerComplete;
  Stream<Duration> get onPositionChanged => _audioPlayer.onPositionChanged;
  Stream<PlayerState> get onPlayerStateChanged => _audioPlayer.onPlayerStateChanged;

  Future<Duration?> getCurrentPosition() => _audioPlayer.getCurrentPosition();
  Future<void> setPlaybackRate(double rate) => _audioPlayer.setPlaybackRate(rate);

  Playlist _queue = Playlist.empty();
  // Position of the loaded track in [_queue]; -1 when it isn't part of it.
  // Tracked by index, not id, so duplicates in a playlist don't loop.
  int _currentIndex = -1;
  final List<int> _shuffleHistory = [];
  // Id of the track whose source is loaded in [_audioPlayer], so play() can
  // resume a paused track instead of reloading it from the start.
  String? _loadedTrackId;

  Playlist get currentPlaylist => _queue;

  /// The track at the current queue position, if the loaded item is in it.
  Track? get currentQueueTrack => _currentIndex >= 0 ? _queue.tracks[_currentIndex] : null;

  /// Replaces the queue and loads [track] from it. Next/previous then move
  /// through [playlist] starting at that track.
  void playFrom(Playlist playlist, Track track, {String? streamUrl}) {
    _queue = playlist;
    _shuffleHistory.clear();
    _currentIndex = -1;
    addMediaItem(track, streamUrl: streamUrl);
  }

  // A preview is a one-off stream (e.g. a Soulseek temp track) rather than a
  // library track, so it should not advance to a "next" track on completion.
  bool get isPreview => mediaItem.valueOrNull?.extras?['streamUrl'] != null;

  // Mark a finished preview as paused at its start so it can be replayed.
  // Don't touch _audioPlayer here: on iOS the item is already released after
  // natural completion and re-poking it throws. Replay re-sets a fresh source.
  void pausePreviewAtStart() {
    playbackState.add(
      playbackState.value.copyWith(
        playing: false,
        controls: [MediaControl.play],
        updatePosition: Duration.zero,
        processingState: AudioProcessingState.ready,
      ),
    );
  }

  void addMediaItem(Track track, {String? streamUrl}) {
    // Keep the queue position in sync when a caller loads a track directly
    // (e.g. the timing editor), so next/previous continue from it.
    if (currentQueueTrack?.id != track.id) {
      _currentIndex = _queue.tracks.indexWhere((t) => t.id == track.id);
    }
    mediaItem.add(
      MediaItem(
        id: track.id,
        title: track.title,
        artist: track.artist,
        duration: Duration(seconds: track.duration),
        artUri: _artUri(track),
        // streamUrl overrides the default /api/track/{id} source. Used for
        // Soulseek temp previews, which are not regular library tracks.
        extras: streamUrl != null ? {'streamUrl': streamUrl} : null,
      ),
    );
  }

  // Cover art for the OS media notification. Asset placeholders can't be
  // served to the system UI, so only real server covers are passed.
  Uri? _artUri(Track track) {
    final cover = track.cover;
    if (cover.isEmpty || cover.startsWith('assets/')) return null;
    return Uri.tryParse(cover.startsWith('http') ? cover : '${appConfig.baseUrl}$cover');
  }

  /// Drops a deleted track from the queue. If it's the loaded track, playback
  /// stops and the media item is cleared, which also dismisses the OS media
  /// controls. Deliberately not an override of [stop], so a system-initiated
  /// stop keeps its current behaviour.
  Future<void> removeTrack(String trackId) async {
    final tracks = _queue.tracks;
    if (_currentIndex >= 0) {
      final removedBefore = tracks.take(_currentIndex).where((track) => track.id == trackId).length;
      _currentIndex = tracks[_currentIndex].id == trackId ? -1 : _currentIndex - removedBefore;
    }
    _queue = _queue.copyWith(tracks: tracks.where((track) => track.id != trackId).toList());
    // History holds indices that just shifted.
    _shuffleHistory.clear();

    if (mediaItem.valueOrNull?.id != trackId) return;

    await _audioPlayer.stop();
    _loadedTrackId = null;
    mediaItem.add(null);
    playbackState.add(
      playbackState.value.copyWith(
        playing: false,
        controls: [],
        systemActions: const {},
        updatePosition: Duration.zero,
        processingState: AudioProcessingState.idle,
      ),
    );
  }

  @override
  Future<void> seek(Duration position) async {
    try {
      await _audioPlayer.seek(position);
    } catch (_) {
      // The source may already be released (e.g. a finished iOS preview).
      return;
    }
    playbackState.add(playbackState.value.copyWith(updatePosition: position));
  }

  @override
  Future<void> play() async {
    final item = mediaItem.valueOrNull;
    if (item == null) return;

    final streamUrl = item.extras?['streamUrl'] as String?;
    // Same item, merely paused: continue from the current position instead of
    // reloading the source (which restarts at 0 and drops any seek).
    final resumable = _loadedTrackId == item.id && _audioPlayer.state == PlayerState.paused;

    if (streamUrl != null) {
      if (resumable) {
        await _audioPlayer.resume();
      } else {
        await _audioPlayer.play(UrlSource(streamUrl));
        _loadedTrackId = item.id;
      }
      playbackState.add(
        playbackState.value.copyWith(
          playing: true,
          controls: [MediaControl.pause],
          systemActions: const {MediaAction.seek},
          updatePosition: await _audioPlayer.getCurrentPosition() ?? Duration.zero,
          processingState: AudioProcessingState.ready,
        ),
      );
      return;
    }

    final trackId = item.id;
    if (resumable) {
      await _audioPlayer.resume();
    } else {
      final cachedFile = await cacheRepository.retrieveTrack(trackId);
      // A newer request (rapid next taps) replaced the item meanwhile.
      if (mediaItem.valueOrNull?.id != trackId) return;

      if (cachedFile == null) {
        await _audioPlayer.play(UrlSource('${appConfig.baseUrl}/api/track/$trackId'));
      } else {
        await _audioPlayer.play(DeviceFileSource(cachedFile.file.uri.path));
      }
      _loadedTrackId = trackId;
    }

    playbackState.add(
      playbackState.value.copyWith(
        playing: true,
        controls: [MediaControl.skipToPrevious, MediaControl.pause, MediaControl.skipToNext],
        systemActions: const {MediaAction.seek},
        updatePosition: await _audioPlayer.getCurrentPosition() ?? Duration.zero,
        processingState: AudioProcessingState.ready,
      ),
    );
  }

  @override
  Future<void> pause() async {
    await _audioPlayer.pause();

    playbackState.add(
      playbackState.value.copyWith(
        playing: false,
        controls: [MediaControl.skipToPrevious, MediaControl.play, MediaControl.skipToNext],
        systemActions: const {MediaAction.seek},
        updatePosition: await _audioPlayer.getCurrentPosition() ?? Duration.zero,
        processingState: AudioProcessingState.ready,
      ),
    );
  }

  @override
  Future<void> skipToNext() => _skip(forward: true);

  @override
  Future<void> skipToPrevious() => _skip(forward: false);

  /// Called when the loaded track finishes on its own.
  Future<void> onTrackCompleted() => skipToNext();

  Future<void> _skip({required bool forward}) async {
    // Repeat replays the current track, for natural completion as well as
    // explicit next/previous (in-app or from the OS media controls).
    if (settingsRepository.repeat && _currentIndex >= 0 && _isAvailable(_currentIndex)) {
      // Force a reload so a paused track restarts from 0 instead of resuming.
      _loadedTrackId = null;
      return play();
    }

    final nextIndex = settingsRepository.shuffle
        ? _shuffledIndex(forward: forward)
        : _sequentialIndex(forward: forward);

    if (nextIndex == null) return pause();

    if (settingsRepository.shuffle && forward && _currentIndex >= 0) {
      _shuffleHistory.add(_currentIndex);
    }

    _currentIndex = nextIndex;
    addMediaItem(currentPlaylist.tracks[nextIndex]);
    return play();
  }

  /// The next playable index walking the queue in order, wrapping around.
  /// Starts from the current position, so a playlist/artist/favourites queue
  /// never falls back to the library order and duplicates are handled.
  int? _sequentialIndex({required bool forward}) {
    final length = currentPlaylist.tracks.length;
    if (length == 0) return null;

    final step = forward ? 1 : -1;
    // If the current track isn't in the queue, start from its edge.
    var index = _currentIndex >= 0 ? _currentIndex : (forward ? -1 : length);
    for (var i = 0; i < length; i++) {
      index = (index + step) % length;
      if (_isAvailable(index)) return index;
    }
    return null;
  }

  int? _shuffledIndex({required bool forward}) {
    if (!forward) {
      // Previous in shuffle walks back through what was actually played.
      while (_shuffleHistory.isNotEmpty) {
        final index = _shuffleHistory.removeLast();
        if (index < currentPlaylist.tracks.length && _isAvailable(index)) return index;
      }
    }

    final candidates = [
      for (var i = 0; i < currentPlaylist.tracks.length; i++)
        if (i != _currentIndex && _isAvailable(i)) i,
    ];
    if (candidates.isNotEmpty) return candidates[_random.nextInt(candidates.length)];

    // Single playable track: replay it rather than stopping.
    return _currentIndex >= 0 && _isAvailable(_currentIndex) ? _currentIndex : null;
  }

  bool _isAvailable(int index) {
    final isOffline = connectivityStatusRepository.statusSubject.value.contains(ConnectivityResult.none);
    return !isOffline || cacheRepository.items.contains(currentPlaylist.tracks[index].id);
  }
}
