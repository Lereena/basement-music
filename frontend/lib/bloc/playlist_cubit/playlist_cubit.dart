import 'dart:async';

import 'package:basement_music/logger.dart';
import 'package:basement_music/models/playlist.dart';
import 'package:basement_music/repositories/playlists_repository.dart';
import 'package:collection/collection.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'playlist_cubit.freezed.dart';
part 'playlist_state.dart';

class PlaylistCubit extends Cubit<PlaylistState> {
  final PlaylistsRepository playlistsRepository;
  final String playlistId;

  late final StreamSubscription<List<Playlist>> _subscription;

  PlaylistCubit({required this.playlistsRepository, required this.playlistId}) : super(const PlaylistState.initial()) {
    _subscription = playlistsRepository.playlistsSubject.listen((value) {
      final playlist = value.firstWhereOrNull((element) => element.id == playlistId);
      if (playlist != null) _updatePlaylist(playlist);
    });
  }

  @override
  Future<void> close() {
    _subscription.cancel();
    return super.close();
  }

  Future<void> load() async {
    emit(const PlaylistState.loadInProgress());

    try {
      final playlist = await playlistsRepository.getPlaylist(playlistId);

      if (playlist.tracks.isEmpty) {
        emit(PlaylistState.loadedEmpty(title: playlist.title));
      } else {
        emit(PlaylistState.loaded(playlist: playlist));
      }
    } catch (e) {
      emit(const PlaylistState.error());
      logger.e('Error loading playlist: $e');
    }
  }

  void _updatePlaylist(Playlist playlist) {
    if (isClosed) return;
    emit(
      playlist.tracks.isEmpty
          ? PlaylistState.loadedEmpty(title: playlist.title)
          : PlaylistState.loaded(playlist: playlist),
    );
  }
}
