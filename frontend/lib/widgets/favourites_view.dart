import 'package:basement_music/bloc/favourites_cubit/favourites_cubit.dart';
import 'package:basement_music/models/playlist.dart';
import 'package:basement_music/theme/theme.dart';
import 'package:basement_music/widgets/scrollable_placeholder.dart';
import 'package:basement_music/widgets/track_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Favourite tracks list.
///
/// Shared by the Favourites home page and the Library "Favourites" tab.
class FavouritesView extends StatelessWidget {
  const FavouritesView({super.key});

  static Future<void> refresh(BuildContext context) async {
    final cubit = context.read<FavouritesCubit>();
    final newState = cubit.stream.first;
    cubit.loadFavourites();
    await newState;
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<FavouritesCubit, FavouritesState>(
      builder: (context, state) => RefreshIndicator(
        onRefresh: () => refresh(context),
        child: state.when(
          initial: () => const ScrollablePlaceholder(child: SizedBox.shrink()),
          loadInProgress: () => const ScrollablePlaceholder(child: CircularProgressIndicator()),
          loaded: (tracks) => tracks.isEmpty
              ? const ScrollablePlaceholder(child: Text('No favourites yet'))
              : ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  itemCount: tracks.length,
                  itemBuilder: (_, i) => TrackCard(track: tracks[i], openedPlaylist: Playlist.favourites(tracks)),
                ),
          error: () => const ScrollablePlaceholder(child: Text('Failed to load favourites')),
        ),
      ),
    );
  }
}
