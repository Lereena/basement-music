import 'package:dio/dio.dart' hide Headers;
import 'package:retrofit/retrofit.dart';

import 'package:basement_music/models/album.dart';
import 'package:basement_music/models/app_user.dart';
import 'package:basement_music/models/artist.dart';
import 'package:basement_music/models/listen_event.dart';
import 'package:basement_music/models/listen_stats.dart';
import 'package:basement_music/models/lyrics.dart';
import 'package:basement_music/models/metadata_candidates.dart';
import 'package:basement_music/models/playlist.dart';
import 'package:basement_music/models/registration_code.dart';
import 'package:basement_music/models/soulseek_connection.dart';
import 'package:basement_music/models/soulseek_search_results.dart';
import 'package:basement_music/models/soulseek_settings.dart';
import 'package:basement_music/models/soulseek_status.dart';
import 'package:basement_music/models/soulseek_temp_track.dart';
import 'package:basement_music/models/track.dart';
import 'package:basement_music/models/video_info.dart';
import 'package:basement_music/models/wrapped.dart';

part 'rest_client.g.dart';

@RestApi(baseUrl: 'api/')
abstract class RestClient {
  factory RestClient(Dio dio) = _RestClient;

  @GET('/tracks')
  Future<List<Track>> getAllTracks();

  @GET('/tracks/search')
  Future<List<Track>> searchTracks(@Query('query') String query);

  @PATCH('/track/{id}')
  @FormUrlEncoded()
  Future<void> editTrack({
    @Path('id') required String id,
    @Field('artist') required String artist,
    @Field('title') required String title,
    @Field('cover') required String cover,
  });

  @POST('/track/upload')
  @MultiPart()
  Future<void> uploadLocalTracks(
    @Part(name: "files") List<MultipartFile> files,
  );

  @GET('/track/{id}/lyrics/file')
  Future<Lyrics> getFileLyrics(@Path('id') String id);

  @GET('/track/{id}/lyrics/search')
  Future<Lyrics> searchLyrics(@Path('id') String id);

  @POST('/track/{id}/lyrics')
  @FormUrlEncoded()
  Future<Track> saveLyrics({
    @Path('id') required String id,
    @Field('lyrics') required String lyrics,
  });

  @GET('/yt/fetchVideoInfo')
  Future<VideoInfo?> fetchYtVideoInfo(@Query('url') String url);

  @GET('/yt/download')
  Future<void> uploadYtTrack(
    @Query('url') String url,
    @Query('artist') String artist,
    @Query('title') String title,
  );

  @GET('/playlists')
  Future<List<Playlist>> getAllPlaylists();

  @GET('/playlists/search')
  Future<List<Playlist>> searchPlaylists(@Query('query') String query);

  @GET('/playlist/{id}')
  Future<Playlist> getPlaylist(@Path('id') String id);

  @POST('/playlist/create/{name}')
  Future<Playlist> createPlaylist(@Path('name') String name);

  @PATCH('/playlist/{id}')
  @FormUrlEncoded()
  Future<void> editPlaylist({
    @Path('id') required String id,
    @Field('title') required String title,
    @Field('tracks') required List<String> tracks,
  });

  @DELETE('/playlist/{id}')
  Future<void> deletePlaylist(@Path('id') String id);

  @POST('/playlist/{playlistId}/track/{trackId}')
  Future<void> addTrackToPlaylist({
    @Path('playlistId') required String playlistId,
    @Path('trackId') required String trackId,
  });

  @DELETE('/playlist/{playlistId}/track/{trackId}')
  Future<void> removeTrackFromPlaylist({
    @Path('playlistId') required String playlistId,
    @Path('trackId') required String trackId,
  });

  @PATCH('/playlist/{playlistId}/tracks/order')
  Future<void> reorderPlaylistTracks({
    @Path('playlistId') required String playlistId,
    @Body() required Map<String, dynamic> body,
  });

  @GET('/artists')
  Future<List<Artist>> getAllArtists();

  @GET('/artists/search')
  Future<List<Artist>> searchArtists(@Query('query') String query);

  @GET('/artist/{id}')
  Future<Artist> getArtist(@Path('id') String id);

  @PATCH('/artist/{id}/image')
  @MultiPart()
  Future<void> updateArtistImage({
    @Path('id') required String id,
    @Part(name: 'image') required MultipartFile image,
  });

  @PATCH('/artist/{id}')
  @FormUrlEncoded()
  Future<Artist> editArtist({
    @Path('id') required String id,
    @Field('name') required String name,
    @Field('description') required String description,
  });

  @PATCH('/track/{trackId}/artists')
  @FormUrlEncoded()
  Future<Track> setTrackArtists({
    @Path('trackId') required String trackId,
    @Field('artistIds') required List<String> artistIds,
  });

  // Albums
  @GET('/albums')
  Future<List<Album>> getAllAlbums();

  @GET('/album/{id}')
  Future<Album> getAlbum(@Path('id') String id);

  @POST('/album')
  @FormUrlEncoded()
  Future<Album> createAlbum({
    @Field('title') required String title,
    @Field('artistIds') required List<String> artistIds,
  });

  @PATCH('/album/{id}')
  @FormUrlEncoded()
  Future<Album> editAlbum({
    @Path('id') required String id,
    @Field('title') required String title,
    @Field('year') required String year,
  });

  @DELETE('/album/{id}')
  Future<void> deleteAlbum(@Path('id') String id);

  @PATCH('/album/{id}/artists')
  @FormUrlEncoded()
  Future<Album> setAlbumArtists({
    @Path('id') required String id,
    @Field('artistIds') required List<String> artistIds,
  });

  @PATCH('/album/{id}/tracks')
  @FormUrlEncoded()
  Future<Album> setAlbumTracks({
    @Path('id') required String id,
    @Field('trackIds') required List<String> trackIds,
  });

  @PATCH('/track/{trackId}/album')
  @FormUrlEncoded()
  Future<void> setTrackAlbum({
    @Path('trackId') required String trackId,
    @Field('albumId') required String albumId,
  });

  @PATCH('/album/{id}/image')
  @MultiPart()
  Future<void> updateAlbumImage({
    @Path('id') required String id,
    @Part(name: 'image') required MultipartFile image,
  });

  // Metadata (MusicBrainz / CoverArtArchive)
  @GET('/artist/{id}/metadata/search')
  Future<List<ArtistCandidate>> searchArtistMetadata({
    @Path('id') required String id,
    @Query('query') required String query,
  });

  @GET('/artist/{id}/metadata/preview')
  Future<ArtistMetadataPreview> previewArtistMetadata({
    @Path('id') required String id,
    @Query('mbid') required String mbid,
  });

  @POST('/artist/{id}/metadata/apply')
  @FormUrlEncoded()
  Future<Artist> applyArtistMetadata({
    @Path('id') required String id,
    @Field('description') required String description,
    @Field('imageUrl') required String imageUrl,
  });

  @GET('/album/{id}/cover/search')
  Future<List<ReleaseGroupCandidate>> searchAlbumCover({
    @Path('id') required String id,
    @Query('query') required String query,
    @Query('artist') required String artist,
  });

  @POST('/album/{id}/cover/apply')
  @FormUrlEncoded()
  Future<Album> applyAlbumCover({
    @Path('id') required String id,
    @Field('mbid') required String mbid,
  });

  @PATCH('/playlist/{id}/image')
  @MultiPart()
  Future<void> updatePlaylistImage({
    @Path('id') required String id,
    @Part(name: 'image') required MultipartFile image,
  });

  // Auth
  @POST('/auth/register')
  Future<AppUser> register(@Body() Map<String, dynamic> body);

  @GET('/auth/me')
  Future<AppUser> getMe();

  // Favourites
  @GET('/user/favourites')
  Future<List<Track>> getFavourites();

  @POST('/user/favourites/{trackId}')
  Future<void> addFavourite(@Path('trackId') String trackId);

  @DELETE('/user/favourites/{trackId}')
  Future<void> removeFavourite(@Path('trackId') String trackId);

  @GET('/user/favourites/playlists')
  Future<List<Playlist>> getFavouritePlaylists();

  @POST('/user/favourites/playlists/{playlistId}')
  Future<void> addFavouritePlaylist(@Path('playlistId') String playlistId);

  @DELETE('/user/favourites/playlists/{playlistId}')
  Future<void> removeFavouritePlaylist(@Path('playlistId') String playlistId);

  // Stats
  @POST('/user/listens')
  Future<void> postListens(@Body() List<ListenEvent> events);

  @GET('/admin/listens')
  Future<ListenStatsPage> getListenStats(@Query('page') int page, @Query('page_size') int pageSize);

  // Wrapped
  @GET('/user/wrapped')
  Future<UserWrapped> getMyWrapped();

  @POST('/user/wrapped/seen')
  Future<void> markWrappedSeen();

  @GET('/admin/wrapped')
  Future<WrappedCampaign> getWrappedCampaign(@Query('year') int year);

  @POST('/admin/wrapped/generate')
  @FormUrlEncoded()
  Future<WrappedCampaign> generateWrapped(@Field('year') int year);

  @POST('/admin/wrapped/publish')
  Future<WrappedCampaign> publishWrapped(@Body() Map<String, dynamic> body);

  @POST('/admin/wrapped/unpublish')
  @FormUrlEncoded()
  Future<WrappedCampaign> unpublishWrapped(@Field('year') int year);

  @GET('/admin/wrapped/preview')
  Future<UserWrapped> previewWrapped(@Query('year') int year);

  // Admin
  @DELETE('/admin/track/{id}')
  Future<void> deleteTrack(@Path('id') String id);

  @DELETE('/admin/artist/{id}')
  Future<void> deleteArtist(@Path('id') String id);

  @POST('/admin/registration-codes')
  Future<RegistrationCode> generateRegistrationCode();

  @GET('/admin/registration-codes')
  Future<List<RegistrationCode>> getRegistrationCodes();

  // Soulseek
  @POST('/admin/soulseek/credentials')
  @FormUrlEncoded()
  Future<void> setSoulseekCredentials({
    @Field('username') required String username,
    @Field('password') required String password,
  });

  @GET('/admin/soulseek/status')
  Future<SoulseekStatus> getSoulseekStatus();

  @POST('/admin/soulseek/disconnect')
  Future<void> disconnectSoulseek();

  @GET('/admin/soulseek/settings')
  Future<SoulseekSettings> getSoulseekSettings();

  @POST('/admin/soulseek/settings')
  @FormUrlEncoded()
  Future<void> setSoulseekSettings({@Field('minutes') required int minutes});

  @GET('/soulseek/connection')
  Future<SoulseekConnection> getSoulseekConnection();

  @GET('/soulseek/search')
  Future<SoulseekSearchTicket> startSoulseekSearch(@Query('q') String query);

  @GET('/soulseek/search/results')
  Future<SoulseekSearchResults> getSoulseekSearchResults(@Query('ticket') int ticket);

  @POST('/soulseek/preload')
  @FormUrlEncoded()
  Future<SoulseekTempTrack> preloadSoulseekTrack({
    @Field('username') required String username,
    @Field('filename') required String filename,
  });

  @POST('/soulseek/save')
  @FormUrlEncoded()
  Future<Track> saveSoulseekTrack({
    @Field('id') required String id,
    @Field('artist') required String artist,
    @Field('title') required String title,
  });

  @DELETE('/soulseek/temp')
  Future<void> cleanupSoulseekSession();
}
