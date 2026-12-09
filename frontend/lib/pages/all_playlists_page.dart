import 'package:basement_music/bloc/playlists_cubit/playlists_cubit.dart';
import 'package:basement_music/repositories/repositories.dart';
import 'package:basement_music/theme/theme.dart';
import 'package:basement_music/utils/horizontal_space_reducer.dart';
import 'package:basement_music/widgets/app_bar.dart';
import 'package:basement_music/widgets/create_playlist.dart';
import 'package:basement_music/widgets/playlist_grid.dart';
import 'package:basement_music/widgets/scrollable_placeholder.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Every playlist — opened from "More" on the Playlists tab.
class AllPlaylistsPage extends StatelessWidget {
  const AllPlaylistsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => PlaylistsCubit(
        playlistsRepository: context.read<PlaylistsRepository>(),
        connectivityStatusRepository: context.read<ConnectivityStatusRepository>(),
      )..loadPlaylists(),
      child: const _AllPlaylistsPage(),
    );
  }
}

class _AllPlaylistsPage extends StatelessWidget {
  const _AllPlaylistsPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: BasementAppBar(title: 'All playlists'),
      floatingActionButton: FloatingActionButton(
        onPressed: () => CreatePlaylistDialog.show(context: context),
        child: const Icon(Icons.add),
      ),
      body: HorizontalSpaceReducer(
        child: BlocBuilder<PlaylistsCubit, PlaylistsState>(
          builder: (context, state) => RefreshIndicator(
            onRefresh: () => context.read<PlaylistsCubit>().loadPlaylists(),
            child: state.when(
              loading: () => const ScrollablePlaceholder(child: CircularProgressIndicator()),
              empty: () => const ScrollablePlaceholder(child: Text('No playlists')),
              loaded: (playlists) => CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.sm)),
                  SliverPlaylistGrid(playlists: playlists),
                  const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.sm)),
                ],
              ),
              error: () => const ScrollablePlaceholder(child: Text('Error loading playlists')),
            ),
          ),
        ),
      ),
    );
  }
}
