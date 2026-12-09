import 'package:basement_music/bloc/favourite_playlists_cubit/favourite_playlists_cubit.dart';
import 'package:basement_music/bloc/favourites_cubit/favourites_cubit.dart';
import 'package:basement_music/models/playlist.dart';
import 'package:basement_music/routing/routes.dart';
import 'package:basement_music/theme/theme.dart';
import 'package:basement_music/widgets/playlist_card.dart';
import 'package:basement_music/widgets/scrollable_placeholder.dart';
import 'package:basement_music/widgets/track_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Favourite playlists (horizontal section) followed by favourite tracks.
///
/// Shared by the Favourites home page and the Library "Favourites" tab.
class FavouritesView extends StatelessWidget {
  const FavouritesView({super.key});

  static Future<void> refresh(BuildContext context) async {
    final tracksCubit = context.read<FavouritesCubit>();
    final playlistsCubit = context.read<FavouritePlaylistsCubit>();
    final tracksLoaded = tracksCubit.stream.first;
    final playlistsLoaded = playlistsCubit.stream.firstWhere(
      (s) => s.maybeWhen(loaded: (_) => true, error: () => true, orElse: () => false),
    );
    tracksCubit.loadFavourites();
    playlistsCubit.load();
    await Future.wait([tracksLoaded, playlistsLoaded]);
  }

  @override
  Widget build(BuildContext context) {
    final playlists = context.select<FavouritePlaylistsCubit, List<Playlist>>(
      (cubit) => cubit.state.maybeWhen(loaded: (playlists) => playlists, orElse: () => const []),
    );

    return BlocBuilder<FavouritesCubit, FavouritesState>(
      builder: (context, state) => RefreshIndicator(
        onRefresh: () => refresh(context),
        child: state.when(
          initial: () => const ScrollablePlaceholder(child: SizedBox.shrink()),
          loadInProgress: () => const ScrollablePlaceholder(child: CircularProgressIndicator()),
          loaded: (tracks) => tracks.isEmpty && playlists.isEmpty
              ? const ScrollablePlaceholder(child: Text('No favourites yet'))
              : _FavouritesList(tracks: Playlist.favourites(tracks), playlists: playlists),
          error: () => const ScrollablePlaceholder(child: Text('Failed to load favourites')),
        ),
      ),
    );
  }
}

class _FavouritesList extends StatelessWidget {
  final Playlist tracks;
  final List<Playlist> playlists;

  const _FavouritesList({required this.tracks, required this.playlists});

  @override
  Widget build(BuildContext context) {
    final hasPlaylists = playlists.isNotEmpty;

    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        if (hasPlaylists) ...[
          const SliverToBoxAdapter(child: _SectionHeader(title: 'Playlists')),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 80,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                itemCount: playlists.length,
                separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
                itemBuilder: (context, index) => SizedBox(
                  width: 260,
                  child: PlaylistCard(
                    playlist: playlists[index],
                    onTap: () => context.go(RouteName.playlist(playlists[index].id)),
                  ),
                ),
              ),
            ),
          ),
          const SliverToBoxAdapter(child: _SectionHeader(title: 'Tracks')),
        ] else
          const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.sm)),
        if (tracks.tracks.isEmpty)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(AppSpacing.lg),
              child: Center(child: Text('No favourite tracks yet')),
            ),
          )
        else
          SliverList.builder(
            itemCount: tracks.tracks.length,
            itemBuilder: (_, i) => TrackCard(track: tracks.tracks[i], openedPlaylist: tracks),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.sm)),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.md, AppSpacing.md, AppSpacing.sm),
      child: Text(title, style: context.textTheme.titleMedium),
    );
  }
}
