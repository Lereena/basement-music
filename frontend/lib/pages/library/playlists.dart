part of 'library_page.dart';

/// How many playlists each section of the Playlists tab previews before "More".
const _sectionPreviewCount = 3;

class _Playlists extends StatelessWidget {
  const _Playlists();

  Future<void> _refresh(BuildContext context) async {
    final playlistsCubit = context.read<PlaylistsCubit>();
    final favouritesCubit = context.read<FavouritePlaylistsCubit>();
    await Future.wait([playlistsCubit.loadPlaylists(), favouritesCubit.load()]);
  }

  @override
  Widget build(BuildContext context) {
    final favourites = context.select<FavouritePlaylistsCubit, List<Playlist>>(
      (cubit) => cubit.state.maybeWhen(loaded: (playlists) => playlists, orElse: () => const []),
    );

    return BlocBuilder<PlaylistsCubit, PlaylistsState>(
      builder: (context, state) => RefreshIndicator(
        onRefresh: () => _refresh(context),
        child: state.when(
          loading: () => const ScrollablePlaceholder(child: CircularProgressIndicator()),
          empty: () => ScrollablePlaceholder(child: Text('No playlists', style: Theme.of(context).textTheme.bodyLarge)),
          loaded: (playlists) => CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              if (favourites.isNotEmpty)
                ..._section(context, title: 'Favourites', playlists: favourites, moreRoute: RouteName.favouritePlaylists),
              ..._section(context, title: 'All playlists', playlists: playlists, moreRoute: RouteName.allPlaylists),
              const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.sm)),
            ],
          ),
          error: () => const ScrollablePlaceholder(child: Text('Error loading playlists')),
        ),
      ),
    );
  }

  /// A titled section showing up to [_sectionPreviewCount] playlists, with a
  /// "More" button leading to [moreRoute] when there are more.
  List<Widget> _section(
    BuildContext context, {
    required String title,
    required List<Playlist> playlists,
    required String moreRoute,
  }) => [
    SliverToBoxAdapter(
      child: PlaylistSectionHeader(
        title: title,
        trailing: playlists.length > _sectionPreviewCount
            ? TextButton.icon(
                onPressed: () => context.go(moreRoute),
                label: const Text('More'),
                icon: const Icon(Icons.chevron_right),
                iconAlignment: IconAlignment.end,
              )
            : null,
      ),
    ),
    SliverPlaylistGrid(playlists: playlists.take(_sectionPreviewCount).toList()),
  ];
}
