import 'package:basement_music/bloc/favourite_playlists_cubit/favourite_playlists_cubit.dart';
import 'package:basement_music/models/playlist.dart';
import 'package:basement_music/routing/breakpoints.dart';
import 'package:basement_music/routing/routes.dart';
import 'package:basement_music/theme/theme.dart';
import 'package:basement_music/widgets/playlist_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Responsive sliver grid of [PlaylistCard]s that marks favourite playlists.
class SliverPlaylistGrid extends StatelessWidget {
  final List<Playlist> playlists;

  const SliverPlaylistGrid({super.key, required this.playlists});

  static int _crossAxisCount(double width) {
    if (width >= kLargeBreakpoint) return 3;
    if (width >= kSmallBreakpoint) return 2;
    return 1;
  }

  @override
  Widget build(BuildContext context) {
    final favouriteIds = context.select<FavouritePlaylistsCubit, Set<String>>(
      (cubit) => cubit.state.maybeWhen(loaded: (p) => {for (final e in p) e.id}, orElse: () => const {}),
    );

    return SliverLayoutBuilder(
      builder: (context, constraints) => SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        sliver: SliverGrid.builder(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: _crossAxisCount(constraints.crossAxisExtent),
            crossAxisSpacing: AppSpacing.sm,
            mainAxisSpacing: AppSpacing.xs,
            childAspectRatio: 3.6,
          ),
          itemCount: playlists.length,
          itemBuilder: (context, index) => PlaylistCard(
            playlist: playlists[index],
            isFavourite: favouriteIds.contains(playlists[index].id),
            onTap: () => context.go(RouteName.playlist(playlists[index].id)),
          ),
        ),
      ),
    );
  }
}

/// Section title used above playlist groups.
class PlaylistSectionHeader extends StatelessWidget {
  final String title;
  final Widget? trailing;

  const PlaylistSectionHeader({super.key, required this.title, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.md, AppSpacing.xs, AppSpacing.xs),
      child: Row(
        children: [
          Expanded(child: Text(title, style: context.textTheme.titleMedium)),
          ?trailing,
        ],
      ),
    );
  }
}
