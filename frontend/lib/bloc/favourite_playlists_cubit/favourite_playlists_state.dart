part of 'favourite_playlists_cubit.dart';

@freezed
abstract class FavouritePlaylistsState with _$FavouritePlaylistsState {
  const factory FavouritePlaylistsState.initial() = _Initial;
  const factory FavouritePlaylistsState.loading() = _Loading;
  const factory FavouritePlaylistsState.loaded({required List<Playlist> playlists}) = _Loaded;
  const factory FavouritePlaylistsState.error() = _Error;
}
