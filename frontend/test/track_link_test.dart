import 'package:basement_music/models/artist.dart';
import 'package:basement_music/models/track.dart';
import 'package:basement_music/repositories/artists_repository.dart';
import 'package:basement_music/rest_client.dart';
import 'package:basement_music/routing/routes.dart';
import 'package:basement_music/utils/track_link.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeRestClient extends Fake implements RestClient {
  FakeRestClient(this.artists);

  final List<Artist> artists;
  int calls = 0;

  @override
  Future<List<Artist>> getAllArtists() async {
    calls++;
    return artists;
  }
}

Artist artist(String id, String name, List<Track> tracks) => Artist(id: id, name: name, image: null, tracks: tracks);

void main() {
  const solo = Track(id: 't1', title: 'Cha Cha Cha', artist: 'Käärijä');
  const duet = Track(id: 't2', title: 'Aikuinen', artist: 'Käärijä, Vinttikoira');
  const orphan = Track(id: 't3', title: 'Nobody', artist: 'Unknown');

  group('link', () {
    test('points at the artist page with the track selected', () {
      expect(
        TrackLink.build(origin: 'https://basement.madetara.dev', artistId: 'a1', trackId: 't1'),
        'https://basement.madetara.dev/library/artist/a1?track=t1',
      );
    });

    test('artist route without a track is unchanged', () {
      expect(RouteName.artist('a1'), '/library/artist/a1');
    });

    test('round-trips the track id through the query', () {
      final uri = Uri.parse(RouteName.artist('a1', trackId: 'a b&c'));
      expect(uri.queryParameters[RouteName.artistTrackParam], 'a b&c');
    });
  });

  group('primaryArtistOf', () {
    late FakeRestClient client;
    late ArtistsRepository repo;

    setUp(() {
      client = FakeRestClient([
        // Listed out of credit order on purpose.
        artist('a2', 'Vinttikoira', [duet]),
        artist('a1', 'Käärijä', [solo, duet]),
      ]);
      repo = ArtistsRepository(client, baseUrl: '');
    });

    test('fetches artists when the cache does not know the track', () async {
      expect((await repo.primaryArtistOf(solo))?.id, 'a1');
      expect(client.calls, 1);
    });

    test('uses the cache when it knows the track', () async {
      await repo.getAllArtists();
      await repo.primaryArtistOf(solo);
      expect(client.calls, 1);
    });

    test('prefers the first credited artist', () async {
      expect((await repo.primaryArtistOf(duet))?.id, 'a1');
    });

    test('returns null when no artist owns the track', () async {
      expect(await repo.primaryArtistOf(orphan), isNull);
    });
  });
}
