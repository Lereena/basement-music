import 'package:basement_music/models/track.dart';
import 'package:json_annotation/json_annotation.dart';

part 'wrapped.g.dart';

/// A track as captured in a Wrapped report, with the user's play stats.
@JsonSerializable(fieldRename: FieldRename.snake)
class WrappedTrack {
  final String id;
  final String title;
  final String artist;
  final String cover;
  final int duration;
  final String updatedAt;
  final int plays;
  final int minutes;

  const WrappedTrack({
    required this.id,
    required this.title,
    required this.artist,
    this.cover = '',
    this.duration = 0,
    this.updatedAt = '',
    this.plays = 0,
    this.minutes = 0,
  });

  Track toTrack() => Track(
    id: id,
    title: title,
    artist: artist,
    cover: cover,
    duration: duration,
    updatedAt: updatedAt.isEmpty ? null : updatedAt,
  );

  factory WrappedTrack.fromJson(Map<String, dynamic> json) => _$WrappedTrackFromJson(json);
  Map<String, dynamic> toJson() => _$WrappedTrackToJson(this);
}

@JsonSerializable(fieldRename: FieldRename.snake)
class WrappedArtist {
  /// Empty for artists only known by a track's artist string.
  final String id;
  final String name;
  final String image;
  final String updatedAt;
  final int plays;
  final int minutes;
  final WrappedTrack? topTrack;

  const WrappedArtist({
    required this.id,
    required this.name,
    this.image = '',
    this.updatedAt = '',
    this.plays = 0,
    this.minutes = 0,
    this.topTrack,
  });

  factory WrappedArtist.fromJson(Map<String, dynamic> json) => _$WrappedArtistFromJson(json);
  Map<String, dynamic> toJson() => _$WrappedArtistToJson(this);
}

@JsonSerializable(fieldRename: FieldRename.snake)
class WrappedMoment {
  final WrappedTrack track;
  final DateTime at;
  final int plays;

  const WrappedMoment({required this.track, required this.at, this.plays = 0});

  factory WrappedMoment.fromJson(Map<String, dynamic> json) => _$WrappedMomentFromJson(json);
  Map<String, dynamic> toJson() => _$WrappedMomentToJson(this);
}

@JsonSerializable(fieldRename: FieldRename.snake)
class WrappedDay {
  final String date;
  final int minutes;
  final int listens;

  const WrappedDay({required this.date, required this.minutes, required this.listens});

  factory WrappedDay.fromJson(Map<String, dynamic> json) => _$WrappedDayFromJson(json);
  Map<String, dynamic> toJson() => _$WrappedDayToJson(this);
}

@JsonSerializable(fieldRename: FieldRename.snake)
class WrappedHiddenGem {
  final WrappedTrack track;
  final int otherListeners;

  const WrappedHiddenGem({required this.track, required this.otherListeners});

  factory WrappedHiddenGem.fromJson(Map<String, dynamic> json) => _$WrappedHiddenGemFromJson(json);
  Map<String, dynamic> toJson() => _$WrappedHiddenGemToJson(this);
}

@JsonSerializable(fieldRename: FieldRename.snake)
class WrappedCommunity {
  final int listeners;
  final int rank;
  final int topPercent;
  final int avgMinutes;
  final int beatPercent;
  final WrappedArtist? topArtist;
  final WrappedTrack? topTrack;
  final WrappedHiddenGem? hiddenGem;
  final int? tasteMatch;
  final int topArtistFans;

  const WrappedCommunity({
    required this.listeners,
    required this.rank,
    required this.topPercent,
    required this.avgMinutes,
    required this.beatPercent,
    this.topArtist,
    this.topTrack,
    this.hiddenGem,
    this.tasteMatch,
    this.topArtistFans = 0,
  });

  factory WrappedCommunity.fromJson(Map<String, dynamic> json) => _$WrappedCommunityFromJson(json);
  Map<String, dynamic> toJson() => _$WrappedCommunityToJson(this);
}

@JsonSerializable(fieldRename: FieldRename.snake)
class WrappedReport {
  final int year;
  final DateTime generatedAt;
  final int totalMinutes;
  final int listens;
  final int distinctTracks;
  final int distinctArtists;
  final int libraryTracks;
  final int activeDays;
  final int longestStreak;
  final int favouritesAdded;
  @JsonKey(defaultValue: <WrappedTrack>[])
  final List<WrappedTrack> topTracks;
  @JsonKey(defaultValue: <WrappedArtist>[])
  final List<WrappedArtist> topArtists;
  final WrappedMoment? firstListen;
  final WrappedMoment? onRepeat;
  final WrappedDay? biggestDay;
  final List<int> monthlyMinutes;

  /// Minutes per hour of week in UTC; index = weekday * 24 + hour, Monday = 0.
  final List<int> hourOfWeekUtc;
  final WrappedCommunity community;

  const WrappedReport({
    required this.year,
    required this.generatedAt,
    required this.totalMinutes,
    required this.listens,
    required this.distinctTracks,
    required this.distinctArtists,
    required this.libraryTracks,
    required this.activeDays,
    required this.longestStreak,
    required this.favouritesAdded,
    required this.topTracks,
    required this.topArtists,
    required this.firstListen,
    required this.onRepeat,
    required this.biggestDay,
    required this.monthlyMinutes,
    required this.hourOfWeekUtc,
    required this.community,
  });

  /// Hour-of-week minutes rotated into the device's timezone.
  List<int> hourOfWeekLocal([Duration? offset]) {
    final shift = ((offset ?? DateTime.now().timeZoneOffset).inMinutes / 60).round();
    final local = List<int>.filled(168, 0);
    for (var i = 0; i < hourOfWeekUtc.length && i < 168; i++) {
      local[(i + shift) % 168] += hourOfWeekUtc[i];
    }
    return local;
  }

  factory WrappedReport.fromJson(Map<String, dynamic> json) => _$WrappedReportFromJson(json);
  Map<String, dynamic> toJson() => _$WrappedReportToJson(this);
}

/// The current user's Wrapped as served by `GET /user/wrapped`.
@JsonSerializable(fieldRename: FieldRename.snake)
class UserWrapped {
  final bool available;
  final int? year;
  final DateTime? availableUntil;
  final bool seen;
  final WrappedReport? report;

  const UserWrapped({this.available = false, this.year, this.availableUntil, this.seen = false, this.report});

  factory UserWrapped.fromJson(Map<String, dynamic> json) => _$UserWrappedFromJson(json);
  Map<String, dynamic> toJson() => _$UserWrappedToJson(this);
}

/// Admin view of a year's Wrapped lifecycle.
@JsonSerializable(fieldRename: FieldRename.snake)
class WrappedCampaign {
  final int year;
  final DateTime? generatedAt;
  final int reportsCount;
  final DateTime? publishedAt;
  final DateTime? availableUntil;
  final bool live;

  const WrappedCampaign({
    required this.year,
    this.generatedAt,
    this.reportsCount = 0,
    this.publishedAt,
    this.availableUntil,
    this.live = false,
  });

  bool get isGenerated => generatedAt != null;

  factory WrappedCampaign.fromJson(Map<String, dynamic> json) => _$WrappedCampaignFromJson(json);
  Map<String, dynamic> toJson() => _$WrappedCampaignToJson(this);
}
