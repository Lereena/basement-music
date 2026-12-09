import 'package:basement_music/bloc/artist_cubit/artist_cubit.dart';
import 'package:basement_music/bloc/player_cubit/player_cubit.dart';
import 'package:basement_music/models/album.dart';
import 'package:basement_music/models/artist.dart';
import 'package:basement_music/models/playlist.dart';
import 'package:basement_music/repositories/albums_repository.dart';
import 'package:basement_music/repositories/artists_repository.dart';
import 'package:basement_music/routing/routes.dart';
import 'package:basement_music/theme/theme.dart';
import 'package:basement_music/widgets/copy_on_long_press.dart';
import 'package:basement_music/widgets/dialogs/artist_metadata_dialog.dart';
import 'package:basement_music/widgets/track_card.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class ArtistPage extends StatelessWidget {
  final String artistId;

  /// Track to highlight and scroll to (from a shared link). It is not played.
  final String? selectedTrackId;

  const ArtistPage({super.key, required this.artistId, this.selectedTrackId});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          ArtistCubit(artistsRepository: context.read<ArtistsRepository>(), artistId: artistId)..loadArtist(),
      child: _ArtistPage(artistId: artistId, selectedTrackId: selectedTrackId),
    );
  }
}

class _ArtistPage extends StatelessWidget {
  final String artistId;
  final String? selectedTrackId;

  const _ArtistPage({required this.artistId, this.selectedTrackId});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ArtistCubit, ArtistState>(
      builder: (context, state) => state.when(
        initial: () => const Scaffold(body: SizedBox.shrink()),
        loadInProgress: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
        loaded: (artist) => Scaffold(
          body: _ArtistView(artist: artist, selectedTrackId: selectedTrackId),
        ),
        loadedEmpty: (name) => Scaffold(
          appBar: AppBar(title: Text(name)),
          body: const Center(child: Text('No tracks')),
        ),
        error: () => Scaffold(
          appBar: AppBar(),
          body: const Center(child: Text('Error loading artist')),
        ),
      ),
    );
  }
}

class _ArtistView extends StatefulWidget {
  final Artist artist;
  final String? selectedTrackId;

  const _ArtistView({required this.artist, this.selectedTrackId});

  @override
  State<_ArtistView> createState() => _ArtistViewState();
}

class _ArtistViewState extends State<_ArtistView> {
  static const _maxTracks = 10;

  final _selectedTrackKey = GlobalKey();

  /// The linked track stays highlighted until playback of any track starts.
  late bool _highlightSelected = widget.selectedTrackId != null;

  Artist get artist => widget.artist;

  @override
  void initState() {
    super.initState();
    if (widget.selectedTrackId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _revealSelectedTrack());
    }
  }

  @override
  void didUpdateWidget(covariant _ArtistView oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Linked to another track while this page is already open.
    if (widget.selectedTrackId != oldWidget.selectedTrackId && widget.selectedTrackId != null) {
      _highlightSelected = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _revealSelectedTrack());
    }
  }

  void _revealSelectedTrack() {
    final trackContext = _selectedTrackKey.currentContext;
    if (!mounted || trackContext == null) return;
    Scrollable.ensureVisible(trackContext, alignment: 0.5, duration: AppDurations.slow, curve: Curves.easeOutCubic);
  }

  Future<void> _createAlbum(BuildContext context) async {
    final cubit = context.read<ArtistCubit>();
    final album = await context.read<AlbumsRepository>().createAlbum('Untitled', [artist.id]);
    if (context.mounted) {
      await context.push(RouteName.albumEdit(album.id, isNew: true));
      cubit.loadArtist();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tracks = artist.tracks ?? [];
    final albums = artist.albums ?? [];
    // Always show the linked track, even when it's past the usual preview cut-off.
    final selectedIndex = tracks.indexWhere((t) => t.id == widget.selectedTrackId);
    final visibleTracks = tracks.take(selectedIndex < _maxTracks ? _maxTracks : selectedIndex + 1).toList();

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 240,
            pinned: true,
            actions: [
              IconButton(
                icon: const Icon(Icons.travel_explore),
                tooltip: 'Fetch info',
                onPressed: () => ArtistMetadataDialog.show(
                  context: context,
                  artistId: artist.id,
                  artistName: artist.name,
                  onApplied: () => context.read<ArtistCubit>().loadArtist(),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.edit_outlined),
                onPressed: () async {
                  final cubit = context.read<ArtistCubit>();
                  final deleted = await context.push<bool>(RouteName.artistEdit(artist.id));
                  if (!context.mounted) return;
                  if (deleted == true) {
                    context.canPop() ? context.pop() : context.go(RouteName.library);
                    return;
                  }
                  cubit.loadArtist();
                },
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              title: CopyOnLongPress(
                text: artist.name,
                label: 'Artist name',
                child: Text(
                  artist.name,
                  style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800, letterSpacing: 0.3),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              background: Stack(
                fit: StackFit.expand,
                children: [
                  if (artist.image != null)
                    CachedNetworkImage(
                      imageUrl: artist.image!,
                      fit: BoxFit.cover,
                      errorWidget: (_, _, _) => _imagePlaceholder(theme),
                    )
                  else
                    _imagePlaceholder(theme),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.center,
                        end: Alignment.bottomCenter,
                        stops: const [0.3, 0.9],
                        colors: [
                          theme.colorScheme.surfaceContainerLowest.withAlpha(0),
                          theme.colorScheme.surfaceContainerLowest,
                        ],
                      ),
                    ),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.center,
                        end: Alignment.topCenter,
                        stops: const [0.5, 0.9],
                        colors: [
                          theme.colorScheme.surfaceContainerLowest.withAlpha(0),
                          theme.colorScheme.surfaceContainerLowest,
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (tracks.isNotEmpty) const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.lg)),
          // Eager (non-lazy) list so the linked track is laid out and can be
          // scrolled to; the list is short by design (preview of top tracks).
          SliverToBoxAdapter(
            child: BlocListener<PlayerCubit, PlayerState>(
              listenWhen: (previous, current) =>
                  _highlightSelected &&
                  current.isPlay &&
                  (!previous.isPlay || previous.currentTrack != current.currentTrack),
              listener: (_, _) => setState(() => _highlightSelected = false),
              child: Column(
                children: [
                  for (var index = 0; index < visibleTracks.length; index++)
                    TrackCard(
                      key: index == selectedIndex ? _selectedTrackKey : null,
                      track: visibleTracks[index],
                      containingPlaylist: Playlist.anonymous(visibleTracks),
                      openedPlaylist: Playlist.anonymous(visibleTracks),
                      highlighted: _highlightSelected && index == selectedIndex,
                    ),
                ],
              ),
            ),
          ),
          if (tracks.length > _maxTracks)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: () => context.push(RouteName.artistTracks(artist.id)),
                    child: const Text('See more'),
                  ),
                ),
              ),
            ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, 0),
              child: Text('Albums', style: theme.textTheme.titleMedium),
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 180,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
                children: [
                  for (final album in albums) _AlbumCard(album: album),
                  _NewAlbumCard(onTap: () => _createAlbum(context)),
                ],
              ),
            ),
          ),
          if (artist.description != null && artist.description!.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, 0),
                child: Text('Bio', style: theme.textTheme.titleMedium),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
                child: _ExpandableText(text: artist.description!),
              ),
            ),
          ],
          const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.md)),
        ],
      ),
    );
  }

  Widget _imagePlaceholder(ThemeData theme) =>
      Container(color: theme.colorScheme.primaryContainer, child: const Icon(Icons.person, size: 96));
}

class _ExpandableText extends StatefulWidget {
  final String text;

  const _ExpandableText({required this.text});

  @override
  State<_ExpandableText> createState() => _ExpandableTextState();
}

class _ExpandableTextState extends State<_ExpandableText> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.text,
          maxLines: _expanded ? null : 4,
          overflow: _expanded ? TextOverflow.visible : TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        TextButton(onPressed: () => setState(() => _expanded = !_expanded), child: Text(_expanded ? 'Less' : 'More')),
      ],
    );
  }
}

class _AlbumCard extends StatelessWidget {
  final Album album;

  const _AlbumCard({required this.album});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: () async {
        final cubit = context.read<ArtistCubit>();
        await context.push(RouteName.album(album.id));

        cubit.loadArtist();
      },
      child: Container(
        width: 130,
        margin: const EdgeInsets.only(right: AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: AppRadius.smAll,
                child: album.cover != null
                    ? CachedNetworkImage(
                        imageUrl: album.cover!,
                        width: 130,
                        fit: BoxFit.cover,
                        errorWidget: (_, _, _) => _placeholder(theme),
                      )
                    : _placeholder(theme),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(album.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }

  Widget _placeholder(ThemeData theme) =>
      Container(width: 130, color: theme.colorScheme.surfaceContainerHighest, child: const Icon(Icons.album, size: 48));
}

class _NewAlbumCard extends StatelessWidget {
  final VoidCallback onTap;

  const _NewAlbumCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 130,
        margin: const EdgeInsets.only(right: AppSpacing.md),
        child: Column(
          children: [
            Expanded(
              child: Container(
                width: 130,
                decoration: BoxDecoration(
                  borderRadius: AppRadius.smAll,
                  border: Border.all(color: theme.colorScheme.outline),
                ),
                child: const Icon(Icons.add, size: 40),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text('New album', maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }
}
