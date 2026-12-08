import 'dart:async';

import 'package:basement_music/audio_player_handler.dart';
import 'package:basement_music/models/playlist.dart';
import 'package:basement_music/models/track.dart';
import 'package:basement_music/repositories/lyrics_repository.dart';
import 'package:basement_music/repositories/repositories.dart';
import 'package:collection/collection.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'player_cubit.freezed.dart';
part 'player_state.dart';

class PlayerCubit extends Cubit<PlayerState> {
  final TracksRepository tracksRepository;
  final AudioPlayerHandler audioHandler;
  final LyricsRepository lyricsRepository;

  PlayerCubit({required this.tracksRepository, required this.audioHandler, required this.lyricsRepository})
    : super(PlayerState.initial(currentTrack: Track.empty())) {
    audioHandler.onPlayerComplete.listen((_) {
      // Previews (Soulseek temp tracks) pause back at the start for replay
      // instead of advancing to a next track.
      if (audioHandler.isPreview) {
        audioHandler.pausePreviewAtStart();
        emit(PlayerState.pause(currentTrack: state.currentTrack));
      } else {
        _afterSkip(audioHandler.onTrackCompleted());
      }
    });

    audioHandler.playbackState.listen((playbackState) {
      if (playbackState.playing) {
        _playByExternalControls();
      } else {
        _pauseExternally();
      }
    });

    tracksRepository.deletedTrackIds.listen(_onTrackDeleted);

    tracksRepository.tracksSubject.listen((tracks) {
      if (state.currentTrack != Track.empty()) {
        final currentTrack = tracks.firstWhereOrNull((track) => track.id == state.currentTrack.id);
        if (currentTrack != null) {
          _updateTrack(currentTrack);
        }
      }
    });
  }

  /// Starts [track] with [playlist] as the new queue (all tracks if null).
  /// Only for starting playback from a list — to continue the loaded track
  /// use [resume], which keeps the current queue.
  Future<void> play({required Track track, Playlist? playlist, String? streamUrl}) async {
    audioHandler.playFrom(playlist ?? Playlist.anonymous(tracksRepository.items), track, streamUrl: streamUrl);
    await audioHandler.play();
    emit(PlayerState.play(currentTrack: track));
    _warmupFileLyricsProbe(track);
  }

  /// Continues the loaded track without touching the queue.
  Future<void> resume() async {
    if (audioHandler.mediaItem.valueOrNull == null) return;
    await audioHandler.play();
    emit(PlayerState.play(currentTrack: _currentTrack));
    _warmupFileLyricsProbe(_currentTrack);
  }

  Future<void> pause() async {
    await audioHandler.pause();
    emit(PlayerState.pause(currentTrack: state.currentTrack));
  }

  Future<void> next() => _afterSkip(audioHandler.skipToNext());

  Future<void> previous() => _afterSkip(audioHandler.skipToPrevious());

  // A skip pauses instead when nothing in the queue is playable (e.g. offline
  // with nothing cached), so reflect the handler's real state.
  Future<void> _afterSkip(Future<void> skip) async {
    await skip;
    if (isClosed) return;
    if (audioHandler.playbackState.value.playing) {
      emit(PlayerState.play(currentTrack: _currentTrack));
      _warmupFileLyricsProbe(_currentTrack);
    } else {
      emit(PlayerState.pause(currentTrack: _currentTrack));
    }
  }

  void _playByExternalControls() {
    emit(PlayerState.play(currentTrack: _currentTrack));
    _warmupFileLyricsProbe(_currentTrack);
  }

  // Probes for embedded lyrics as soon as a track (that isn't already marked
  // lyrics-having) starts playing, so the three-dots menu never has to fetch
  // on open — it just reads whatever this warmup already learned. The
  // repository cache makes repeat calls for the same track free.
  void _warmupFileLyricsProbe(Track track) {
    if (track.hasLyrics) return;
    unawaited(lyricsRepository.getLyrics(track, LyricsSource.file).catchError((_) => null));
  }

  // A globally deleted track can't be streamed any more: drop it from the queue
  // and, if it's the current one, stop and reset the player so it disappears.
  Future<void> _onTrackDeleted(String trackId) async {
    final wasCurrent = state.currentTrack.id == trackId;
    await audioHandler.removeTrack(trackId);
    if (wasCurrent && !isClosed) emit(PlayerState.initial(currentTrack: Track.empty()));
  }

  void _pauseExternally() {
    emit(PlayerState.pause(currentTrack: state.currentTrack));
  }

  void _updateTrack(Track track) {
    state.maybeMap(
      play: (_) => emit(PlayerState.play(currentTrack: track)),
      orElse: () => emit(PlayerState.pause(currentTrack: track)),
    );
  }

  // Prefers the library copy (freshest metadata), then the queue's own copy —
  // playlist/favourites tracks may not be in the loaded library list.
  Track get _currentTrack {
    final id = audioHandler.mediaItem.valueOrNull?.id;
    final queueTrack = audioHandler.currentQueueTrack;
    return tracksRepository.items.firstWhereOrNull((track) => track.id == id) ??
        (queueTrack?.id == id ? queueTrack : null) ??
        state.currentTrack;
  }
}
