import 'dart:async';

import 'package:basement_music/logger.dart';
import 'package:basement_music/models/track.dart';
import 'package:basement_music/repositories/artists_repository.dart';
import 'package:basement_music/repositories/lyrics_repository.dart';
import 'package:basement_music/repositories/playlists_repository.dart';
import 'package:basement_music/repositories/tracks_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'track_editor_cubit.freezed.dart';
part 'track_editor_state.dart';

class TrackEditorCubit extends Cubit<TrackEditorState> {
  final TracksRepository _tracksRepository;
  final LyricsRepository _lyricsRepository;
  final PlaylistsRepository _playlistsRepository;
  final ArtistsRepository _artistsRepository;

  TrackEditorCubit(this._tracksRepository, this._lyricsRepository, this._playlistsRepository, this._artistsRepository)
    : super(const TrackEditorState.initial());

  Future<void> editTrack({
    required String trackId,
    required String title,
    required String artist,
    required String cover,
  }) async {
    emit(const TrackEditorState.loadInProgress());

    try {
      await _tracksRepository.editTrack(id: trackId, artist: artist, title: title, cover: cover);
      emit(const TrackEditorState.success());
    } catch (e) {
      emit(const TrackEditorState.error());
      logger.e('Error editing track: $e');
    }
  }

  Future<void> uploadLyrics({required Track track, required String lyricsText}) async {
    emit(const TrackEditorState.loadInProgress());

    try {
      final updated = await _lyricsRepository.saveLyrics(track, lyricsText);
      _tracksRepository.applyTrackUpdate(updated);
      emit(const TrackEditorState.success(message: 'Lyrics were saved to the track'));
    } catch (e) {
      emit(const TrackEditorState.error());
      logger.e('Error uploading lyrics: $e');
    }
  }

  /// Deletes the track globally (admin only). The server drops it from every
  /// playlist, favourites, listening history and artist; here the cached
  /// playlists and artists are refetched so open pages stop showing it.
  Future<void> deleteTrack(String trackId) async {
    emit(const TrackEditorState.loadInProgress());

    try {
      await _tracksRepository.deleteTrack(trackId);
    } catch (e) {
      emit(const TrackEditorState.error(message: 'Track was not deleted, please try again later'));
      logger.e('Error deleting track: $e');
      return;
    }

    emit(const TrackEditorState.deleted());

    try {
      await Future.wait([_playlistsRepository.getAllPlaylists(), _artistsRepository.getAllArtists()]);
    } catch (e) {
      logger.w('Track deleted, but refreshing playlists/artists failed: $e');
    }
  }
}
