import 'dart:async';

import 'package:basement_music/models/playlist.dart';
import 'package:basement_music/repositories/playlists_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'favourite_playlists_cubit.freezed.dart';
part 'favourite_playlists_state.dart';

class FavouritePlaylistsCubit extends Cubit<FavouritePlaylistsState> {
  FavouritePlaylistsCubit(this._repo) : super(const FavouritePlaylistsState.initial()) {
    // Playlists were edited, deleted or reloaded elsewhere — refresh titles,
    // covers and track counts, and drop deleted ones. Skip the seeded value.
    _playlistsSubscription = _repo.playlistsSubject.skip(1).listen((_) => _refresh());
  }

  final PlaylistsRepository _repo;
  late final StreamSubscription<List<Playlist>> _playlistsSubscription;

  @override
  Future<void> close() {
    _playlistsSubscription.cancel();
    return super.close();
  }

  Future<void> load() async {
    // Keep showing loaded playlists while refreshing so sections don't flicker.
    state.maybeWhen(loaded: (_) {}, orElse: () => emit(const FavouritePlaylistsState.loading()));
    await _refresh();
  }

  Future<void> _refresh() async {
    try {
      final playlists = await _repo.getFavouritePlaylists();
      if (isClosed) return;
      emit(FavouritePlaylistsState.loaded(playlists: playlists));
    } catch (_) {
      if (isClosed) return;
      // Keep showing what we have if a background refresh fails.
      state.maybeWhen(loaded: (_) {}, orElse: () => emit(const FavouritePlaylistsState.error()));
    }
  }

  bool isFavourite(String playlistId) =>
      state.maybeWhen(loaded: (playlists) => playlists.any((p) => p.id == playlistId), orElse: () => false);

  Future<void> toggleFavourite(String playlistId) async {
    if (isFavourite(playlistId)) {
      await _repo.removeFavouritePlaylist(playlistId);
    } else {
      await _repo.addFavouritePlaylist(playlistId);
    }
    await _refresh();
  }
}
