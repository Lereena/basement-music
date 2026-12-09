import 'package:basement_music/bloc/favourite_playlists_cubit/favourite_playlists_cubit.dart';
import 'package:basement_music/theme/theme.dart';
import 'package:basement_music/utils/horizontal_space_reducer.dart';
import 'package:basement_music/widgets/app_bar.dart';
import 'package:basement_music/widgets/playlist_grid.dart';
import 'package:basement_music/widgets/scrollable_placeholder.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// All favourite playlists — opened from "More" on the Playlists tab.
class FavouritePlaylistsPage extends StatelessWidget {
  const FavouritePlaylistsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: BasementAppBar(title: 'Favourite playlists'),
      body: HorizontalSpaceReducer(
        child: BlocBuilder<FavouritePlaylistsCubit, FavouritePlaylistsState>(
          builder: (context, state) => RefreshIndicator(
            onRefresh: () => context.read<FavouritePlaylistsCubit>().load(),
            child: state.when(
              initial: () => const ScrollablePlaceholder(child: SizedBox.shrink()),
              loading: () => const ScrollablePlaceholder(child: CircularProgressIndicator()),
              loaded: (playlists) => playlists.isEmpty
                  ? const ScrollablePlaceholder(child: Text('No favourite playlists yet'))
                  : CustomScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.sm)),
                        SliverPlaylistGrid(playlists: playlists),
                        const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.sm)),
                      ],
                    ),
              error: () => const ScrollablePlaceholder(child: Text('Failed to load favourite playlists')),
            ),
          ),
        ),
      ),
    );
  }
}
