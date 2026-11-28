import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:basement_music/logger.dart';
import 'package:basement_music/models/album.dart';
import 'package:basement_music/repositories/albums_repository.dart';
import 'package:basement_music/repositories/tracks_repository.dart';

part 'album_cubit.freezed.dart';
part 'album_state.dart';

class AlbumCubit extends Cubit<AlbumState> {
  final AlbumsRepository albumsRepository;
  final String albumId;

  late final StreamSubscription<String> _deletedSubscription;

  AlbumCubit({required this.albumsRepository, required this.albumId, required TracksRepository tracksRepository})
    : super(const AlbumState.initial()) {
    _deletedSubscription = tracksRepository.deletedTrackIds.listen(_removeTrack);
  }

  @override
  Future<void> close() {
    _deletedSubscription.cancel();
    return super.close();
  }

  void _removeTrack(String trackId) {
    if (isClosed) return;
    state.maybeWhen(
      loaded: (album) {
        if (album.tracks.any((t) => t.id == trackId)) {
          emit(AlbumState.loaded(album: album.copyWith(tracks: album.tracks.where((t) => t.id != trackId).toList())));
        }
      },
      orElse: () {},
    );
  }

  Future<void> loadAlbum() async {
    emit(const AlbumState.loading());
    try {
      final album = await albumsRepository.getAlbum(albumId);
      emit(AlbumState.loaded(album: album));
    } catch (e) {
      emit(const AlbumState.error());
      logger.e('Error loading album: $e');
    }
  }

  Future<void> deleteAlbum() async {
    try {
      await albumsRepository.deleteAlbum(albumId);
    } catch (e) {
      emit(const AlbumState.error());
      logger.e('Error deleting album: $e');
    }
  }
}
