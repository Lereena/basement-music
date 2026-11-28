import 'dart:async';

import 'package:basement_music/models/track.dart';
import 'package:basement_music/repositories/favourites_repository.dart';
import 'package:basement_music/repositories/tracks_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'favourites_cubit.freezed.dart';
part 'favourites_state.dart';

class FavouritesCubit extends Cubit<FavouritesState> {
  FavouritesCubit(this._repo, {required TracksRepository tracksRepository}) : super(const FavouritesState.initial()) {
    _deletedSubscription = tracksRepository.deletedTrackIds.listen(_removeTrack);
  }

  final FavouritesRepository _repo;
  late final StreamSubscription<String> _deletedSubscription;

  @override
  Future<void> close() {
    _deletedSubscription.cancel();
    return super.close();
  }

  Future<void> loadFavourites() async {
    emit(const FavouritesState.loadInProgress());
    await _refresh();
  }

  Future<void> _refresh() async {
    try {
      final tracks = await _repo.getFavourites();
      emit(FavouritesState.loaded(tracks: tracks));
    } catch (_) {
      emit(const FavouritesState.error());
    }
  }

  /// Drops a track that no longer exists (deleted globally) without a refetch.
  void _removeTrack(String trackId) {
    if (isClosed) return;
    state.maybeWhen(
      loaded: (tracks) => emit(FavouritesState.loaded(tracks: tracks.where((t) => t.id != trackId).toList())),
      orElse: () {},
    );
  }

  bool isFavourite(String trackId) =>
      state.maybeWhen(loaded: (tracks) => tracks.any((t) => t.id == trackId), orElse: () => false);

  Future<void> toggleFavourite(String trackId) async {
    if (isFavourite(trackId)) {
      await _repo.removeFavourite(trackId);
    } else {
      await _repo.addFavourite(trackId);
    }
    await _refresh();
  }
}
