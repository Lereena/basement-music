// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'wrapped.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

WrappedTrack _$WrappedTrackFromJson(Map<String, dynamic> json) => WrappedTrack(
  id: json['id'] as String,
  title: json['title'] as String,
  artist: json['artist'] as String,
  cover: json['cover'] as String? ?? '',
  duration: (json['duration'] as num?)?.toInt() ?? 0,
  updatedAt: json['updated_at'] as String? ?? '',
  plays: (json['plays'] as num?)?.toInt() ?? 0,
  minutes: (json['minutes'] as num?)?.toInt() ?? 0,
);

Map<String, dynamic> _$WrappedTrackToJson(WrappedTrack instance) =>
    <String, dynamic>{
      'id': instance.id,
      'title': instance.title,
      'artist': instance.artist,
      'cover': instance.cover,
      'duration': instance.duration,
      'updated_at': instance.updatedAt,
      'plays': instance.plays,
      'minutes': instance.minutes,
    };

WrappedArtist _$WrappedArtistFromJson(Map<String, dynamic> json) =>
    WrappedArtist(
      id: json['id'] as String,
      name: json['name'] as String,
      image: json['image'] as String? ?? '',
      updatedAt: json['updated_at'] as String? ?? '',
      plays: (json['plays'] as num?)?.toInt() ?? 0,
      minutes: (json['minutes'] as num?)?.toInt() ?? 0,
      topTrack: json['top_track'] == null
          ? null
          : WrappedTrack.fromJson(json['top_track'] as Map<String, dynamic>),
    );

Map<String, dynamic> _$WrappedArtistToJson(WrappedArtist instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'image': instance.image,
      'updated_at': instance.updatedAt,
      'plays': instance.plays,
      'minutes': instance.minutes,
      'top_track': instance.topTrack,
    };

WrappedMoment _$WrappedMomentFromJson(Map<String, dynamic> json) =>
    WrappedMoment(
      track: WrappedTrack.fromJson(json['track'] as Map<String, dynamic>),
      at: DateTime.parse(json['at'] as String),
      plays: (json['plays'] as num?)?.toInt() ?? 0,
    );

Map<String, dynamic> _$WrappedMomentToJson(WrappedMoment instance) =>
    <String, dynamic>{
      'track': instance.track,
      'at': instance.at.toIso8601String(),
      'plays': instance.plays,
    };

WrappedDay _$WrappedDayFromJson(Map<String, dynamic> json) => WrappedDay(
  date: json['date'] as String,
  minutes: (json['minutes'] as num).toInt(),
  listens: (json['listens'] as num).toInt(),
);

Map<String, dynamic> _$WrappedDayToJson(WrappedDay instance) =>
    <String, dynamic>{
      'date': instance.date,
      'minutes': instance.minutes,
      'listens': instance.listens,
    };

WrappedHiddenGem _$WrappedHiddenGemFromJson(Map<String, dynamic> json) =>
    WrappedHiddenGem(
      track: WrappedTrack.fromJson(json['track'] as Map<String, dynamic>),
      otherListeners: (json['other_listeners'] as num).toInt(),
    );

Map<String, dynamic> _$WrappedHiddenGemToJson(WrappedHiddenGem instance) =>
    <String, dynamic>{
      'track': instance.track,
      'other_listeners': instance.otherListeners,
    };

WrappedCommunity _$WrappedCommunityFromJson(Map<String, dynamic> json) =>
    WrappedCommunity(
      listeners: (json['listeners'] as num).toInt(),
      rank: (json['rank'] as num).toInt(),
      topPercent: (json['top_percent'] as num).toInt(),
      avgMinutes: (json['avg_minutes'] as num).toInt(),
      beatPercent: (json['beat_percent'] as num).toInt(),
      topArtist: json['top_artist'] == null
          ? null
          : WrappedArtist.fromJson(json['top_artist'] as Map<String, dynamic>),
      topTrack: json['top_track'] == null
          ? null
          : WrappedTrack.fromJson(json['top_track'] as Map<String, dynamic>),
      hiddenGem: json['hidden_gem'] == null
          ? null
          : WrappedHiddenGem.fromJson(
              json['hidden_gem'] as Map<String, dynamic>,
            ),
      tasteMatch: (json['taste_match'] as num?)?.toInt(),
      topArtistFans: (json['top_artist_fans'] as num?)?.toInt() ?? 0,
    );

Map<String, dynamic> _$WrappedCommunityToJson(WrappedCommunity instance) =>
    <String, dynamic>{
      'listeners': instance.listeners,
      'rank': instance.rank,
      'top_percent': instance.topPercent,
      'avg_minutes': instance.avgMinutes,
      'beat_percent': instance.beatPercent,
      'top_artist': instance.topArtist,
      'top_track': instance.topTrack,
      'hidden_gem': instance.hiddenGem,
      'taste_match': instance.tasteMatch,
      'top_artist_fans': instance.topArtistFans,
    };

WrappedReport _$WrappedReportFromJson(Map<String, dynamic> json) =>
    WrappedReport(
      year: (json['year'] as num).toInt(),
      generatedAt: DateTime.parse(json['generated_at'] as String),
      totalMinutes: (json['total_minutes'] as num).toInt(),
      listens: (json['listens'] as num).toInt(),
      distinctTracks: (json['distinct_tracks'] as num).toInt(),
      distinctArtists: (json['distinct_artists'] as num).toInt(),
      libraryTracks: (json['library_tracks'] as num).toInt(),
      activeDays: (json['active_days'] as num).toInt(),
      longestStreak: (json['longest_streak'] as num).toInt(),
      favouritesAdded: (json['favourites_added'] as num).toInt(),
      topTracks:
          (json['top_tracks'] as List<dynamic>?)
              ?.map((e) => WrappedTrack.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      topArtists:
          (json['top_artists'] as List<dynamic>?)
              ?.map((e) => WrappedArtist.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      firstListen: json['first_listen'] == null
          ? null
          : WrappedMoment.fromJson(
              json['first_listen'] as Map<String, dynamic>,
            ),
      onRepeat: json['on_repeat'] == null
          ? null
          : WrappedMoment.fromJson(json['on_repeat'] as Map<String, dynamic>),
      biggestDay: json['biggest_day'] == null
          ? null
          : WrappedDay.fromJson(json['biggest_day'] as Map<String, dynamic>),
      monthlyMinutes: (json['monthly_minutes'] as List<dynamic>)
          .map((e) => (e as num).toInt())
          .toList(),
      hourOfWeekUtc: (json['hour_of_week_utc'] as List<dynamic>)
          .map((e) => (e as num).toInt())
          .toList(),
      community: WrappedCommunity.fromJson(
        json['community'] as Map<String, dynamic>,
      ),
    );

Map<String, dynamic> _$WrappedReportToJson(WrappedReport instance) =>
    <String, dynamic>{
      'year': instance.year,
      'generated_at': instance.generatedAt.toIso8601String(),
      'total_minutes': instance.totalMinutes,
      'listens': instance.listens,
      'distinct_tracks': instance.distinctTracks,
      'distinct_artists': instance.distinctArtists,
      'library_tracks': instance.libraryTracks,
      'active_days': instance.activeDays,
      'longest_streak': instance.longestStreak,
      'favourites_added': instance.favouritesAdded,
      'top_tracks': instance.topTracks,
      'top_artists': instance.topArtists,
      'first_listen': instance.firstListen,
      'on_repeat': instance.onRepeat,
      'biggest_day': instance.biggestDay,
      'monthly_minutes': instance.monthlyMinutes,
      'hour_of_week_utc': instance.hourOfWeekUtc,
      'community': instance.community,
    };

UserWrapped _$UserWrappedFromJson(Map<String, dynamic> json) => UserWrapped(
  available: json['available'] as bool? ?? false,
  year: (json['year'] as num?)?.toInt(),
  availableUntil: json['available_until'] == null
      ? null
      : DateTime.parse(json['available_until'] as String),
  seen: json['seen'] as bool? ?? false,
  report: json['report'] == null
      ? null
      : WrappedReport.fromJson(json['report'] as Map<String, dynamic>),
);

Map<String, dynamic> _$UserWrappedToJson(UserWrapped instance) =>
    <String, dynamic>{
      'available': instance.available,
      'year': instance.year,
      'available_until': instance.availableUntil?.toIso8601String(),
      'seen': instance.seen,
      'report': instance.report,
    };

WrappedCampaign _$WrappedCampaignFromJson(Map<String, dynamic> json) =>
    WrappedCampaign(
      year: (json['year'] as num).toInt(),
      generatedAt: json['generated_at'] == null
          ? null
          : DateTime.parse(json['generated_at'] as String),
      reportsCount: (json['reports_count'] as num?)?.toInt() ?? 0,
      publishedAt: json['published_at'] == null
          ? null
          : DateTime.parse(json['published_at'] as String),
      availableUntil: json['available_until'] == null
          ? null
          : DateTime.parse(json['available_until'] as String),
      live: json['live'] as bool? ?? false,
    );

Map<String, dynamic> _$WrappedCampaignToJson(WrappedCampaign instance) =>
    <String, dynamic>{
      'year': instance.year,
      'generated_at': instance.generatedAt?.toIso8601String(),
      'reports_count': instance.reportsCount,
      'published_at': instance.publishedAt?.toIso8601String(),
      'available_until': instance.availableUntil?.toIso8601String(),
      'live': instance.live,
    };
