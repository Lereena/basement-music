import 'package:basement_music/app_config.dart';
import 'package:basement_music/logger.dart';
import 'package:basement_music/models/artist.dart';
import 'package:basement_music/models/track.dart';
import 'package:basement_music/repositories/artists_repository.dart';
import 'package:basement_music/routing/routes.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Shareable links to a track: they open the track's artist page with the
/// track highlighted (not playing). The same https URL works in a browser and,
/// via App Links / Universal Links, opens the installed mobile app.
abstract class TrackLink {
  /// Starts resolving the artist page for [track]. Never throws: resolves to
  /// null when the track has no artist or the lookup fails.
  ///
  /// Kick this off when the track menu opens so the copy itself happens right
  /// on tap — browsers only allow clipboard writes close to a user gesture.
  static Future<Artist?> resolveArtist(BuildContext context, Track track) {
    return context.read<ArtistsRepository>().primaryArtistOf(track).catchError((Object e) {
      logger.e('Error resolving artist for track link: $e');
      return null;
    });
  }

  static String build({required String origin, required String artistId, required String trackId}) =>
      '$origin${RouteName.artist(artistId, trackId: trackId)}';

  /// Copies the link for [track] and reports the outcome in a snackbar.
  static Future<void> copy(BuildContext context, Track track, Future<Artist?> artistFuture) async {
    final messenger = ScaffoldMessenger.of(context);
    final origin = kIsWeb ? Uri.base.origin : context.read<AppConfig>().webUrl;

    final artist = await artistFuture;
    if (artist == null) {
      messenger.showSnackBar(const SnackBar(content: Text('This track has no artist page to link to')));
      return;
    }

    try {
      await Clipboard.setData(
        ClipboardData(
          text: build(origin: origin, artistId: artist.id, trackId: track.id),
        ),
      );
      messenger.showSnackBar(const SnackBar(content: Text('Link copied')));
    } catch (e) {
      logger.e('Error copying track link: $e');
      messenger.showSnackBar(const SnackBar(content: Text('Could not copy link')));
    }
  }
}
