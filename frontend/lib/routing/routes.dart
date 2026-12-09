abstract class RouteName {
  static String get initial => '/';
  static String get login => '/login';

  /// Query parameter on [login] / [registerCode] holding the location to return
  /// to after authentication, so deep links survive the sign-in flow.
  static const fromParam = 'from';
  static String get registerCode => '/register-code';
  static String get tracks => '/tracks';
  static String get library => '/library';
  static String get allPlaylists => '/library/playlists/all';
  static String get favouritePlaylists => '/library/playlists/favourites';
  static String playlist(String id) => '/library/playlist/$id';
  static String playlistEdit(String id) => '/library/playlist/$id/edit';

  /// Query parameter on [artist] that highlights (without playing) a track.
  static const artistTrackParam = 'track';
  static String artist(String id, {String? trackId}) =>
      '/library/artist/$id${trackId != null ? '?$artistTrackParam=${Uri.encodeQueryComponent(trackId)}' : ''}';
  static String artistTracks(String id) => '/library/artist/$id/tracks';
  static String artistEdit(String id) => '/library/artist/$id/edit';
  static String lyricsTiming(String id, String source) => '/track/$id/lyricsTiming?source=$source';
  static String album(String id) => '/library/album/$id';
  static String albumEdit(String id, {bool isNew = false}) => '/library/album/$id/edit${isNew ? '?new=1' : ''}';
  static String get search => '/search';
  static String get settings => '/settings';
  static String get upload => '/upload';
  static String get uploadFromDevice => '/upload/fromDevice';
  static String get uploadFromYoutube => '/upload/fromYoutube';
  static String get uploadFromSoulseek => '/upload/fromSoulseek';
}
