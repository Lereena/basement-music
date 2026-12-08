import 'dart:math' as math;

import 'package:basement_music/models/wrapped.dart';
import 'package:flutter/material.dart';

/// Vivid colour sets for the Wrapped stories, pushed from the app's damask
/// palette (terracotta + sage) towards saturated, poster-like tones.
@immutable
class WrappedPalette {
  final Color base;
  final Color blobA;
  final Color blobB;
  final Color blobC;
  final Color ink;
  final Color accent;

  const WrappedPalette({
    required this.base,
    required this.blobA,
    required this.blobB,
    required this.blobC,
    required this.ink,
    required this.accent,
  });

  static WrappedPalette lerp(WrappedPalette a, WrappedPalette b, double t) => WrappedPalette(
    base: Color.lerp(a.base, b.base, t)!,
    blobA: Color.lerp(a.blobA, b.blobA, t)!,
    blobB: Color.lerp(a.blobB, b.blobB, t)!,
    blobC: Color.lerp(a.blobC, b.blobC, t)!,
    ink: Color.lerp(a.ink, b.ink, t)!,
    accent: Color.lerp(a.accent, b.accent, t)!,
  );

  /// Terracotta sunrise — intro.
  static const ember = WrappedPalette(
    base: Color(0xFF2A0E0A),
    blobA: Color(0xFFE2553A),
    blobB: Color(0xFFFF9F43),
    blobC: Color(0xFFC96646),
    ink: Colors.white,
    accent: Color(0xFFFFD27A),
  );

  /// Electric sage — top artist.
  static const sage = WrappedPalette(
    base: Color(0xFF0B2A1E),
    blobA: Color(0xFF3DBE8B),
    blobB: Color(0xFFB7E36B),
    blobC: Color(0xFF138A72),
    ink: Colors.white,
    accent: Color(0xFFE4FF8A),
  );

  /// Hot rose — top tracks.
  static const rose = WrappedPalette(
    base: Color(0xFF2B0726),
    blobA: Color(0xFFFF4D8D),
    blobB: Color(0xFF8E3BEF),
    blobC: Color(0xFFFF8A65),
    ink: Colors.white,
    accent: Color(0xFFFFC2E0),
  );

  /// Midnight — listening rhythm.
  static const midnight = WrappedPalette(
    base: Color(0xFF0A0B2E),
    blobA: Color(0xFF4C3BEF),
    blobB: Color(0xFFDA6B4E),
    blobC: Color(0xFF1C7CC9),
    ink: Colors.white,
    accent: Color(0xFFFFB38A),
  );

  /// Gold — community comparison.
  static const gold = WrappedPalette(
    base: Color(0xFF2A1A03),
    blobA: Color(0xFFFFB627),
    blobB: Color(0xFFE2553A),
    blobC: Color(0xFF7DB56A),
    ink: Colors.white,
    accent: Color(0xFFFFE08A),
  );

  /// Damask night — summary.
  static const damask = WrappedPalette(
    base: Color(0xFF1C0F0C),
    blobA: Color(0xFFC96646),
    blobB: Color(0xFF8AA67A),
    blobC: Color(0xFFDA9882),
    ink: Colors.white,
    accent: Color(0xFFFFCFB8),
  );
}

class WrappedPaletteTween extends Tween<WrappedPalette> {
  WrappedPaletteTween({required super.begin, required super.end});

  @override
  WrappedPalette lerp(double t) => WrappedPalette.lerp(begin!, end!, t);
}

/// Display type for the stories: heavy, tight, poster-like.
abstract final class WrappedText {
  static TextStyle display(double size, {Color color = Colors.white, FontWeight weight = FontWeight.w900}) =>
      TextStyle(fontSize: size, fontWeight: weight, height: 0.95, letterSpacing: -size * 0.045, color: color);

  static TextStyle title(double size, {Color color = Colors.white}) =>
      TextStyle(fontSize: size, fontWeight: FontWeight.w800, height: 1.1, letterSpacing: -0.4, color: color);

  static TextStyle body(double size, {Color color = Colors.white, FontWeight weight = FontWeight.w500}) =>
      TextStyle(fontSize: size, fontWeight: weight, height: 1.3, color: color);

  static TextStyle eyebrow({Color color = Colors.white}) =>
      TextStyle(fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 2.2, color: color.withValues(alpha: 0.85));
}

String formatThousands(num value) {
  final digits = value.round().abs().toString();
  final buffer = StringBuffer(value < 0 ? '-' : '');
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
    buffer.write(digits[i]);
  }
  return buffer.toString();
}

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const _monthsLong = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];
const weekdayNames = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

String shortMonth(int month) => _months[(month - 1).clamp(0, 11)];
String longMonth(int month) => _monthsLong[(month - 1).clamp(0, 11)];
String formatDay(DateTime d) => '${shortMonth(d.month)} ${d.day}';

String formatHour(int hour) {
  final h = hour % 24;
  if (h == 0) return '12 AM';
  if (h == 12) return '12 PM';
  return h < 12 ? '$h AM' : '${h - 12} PM';
}

/// When during the day a listener is most active.
enum ListeningPersona {
  earlyBird('Early Bird', 'Your mornings had a soundtrack', Icons.wb_twilight_rounded),
  daydreamer('Daydreamer', 'Music kept your days moving', Icons.wb_sunny_rounded),
  goldenHour('Golden Hour Groover', 'Evenings were made for this', Icons.nightlife_rounded),
  nightOwl('Night Owl', 'Your best listening happened after dark', Icons.nights_stay_rounded);

  const ListeningPersona(this.title, this.tagline, this.icon);

  final String title;
  final String tagline;
  final IconData icon;

  static ListeningPersona forHour(int hour) {
    if (hour >= 5 && hour < 11) return earlyBird;
    if (hour >= 11 && hour < 17) return daydreamer;
    if (hour >= 17 && hour < 22) return goldenHour;
    return nightOwl;
  }
}

/// Derived, timezone-aware listening rhythm for the rhythm story.
class WrappedRhythm {
  /// Minutes per local hour of day.
  final List<int> hours;

  /// Minutes per local weekday, Monday first.
  final List<int> weekdays;
  final int peakHour;
  final int peakWeekday;
  final ListeningPersona persona;

  const WrappedRhythm._(this.hours, this.weekdays, this.peakHour, this.peakWeekday, this.persona);

  factory WrappedRhythm.from(WrappedReport report) {
    final week = report.hourOfWeekLocal();
    final hours = List<int>.filled(24, 0);
    final weekdays = List<int>.filled(7, 0);
    for (var i = 0; i < 168; i++) {
      hours[i % 24] += week[i];
      weekdays[i ~/ 24] += week[i];
    }
    int argMax(List<int> values) {
      var best = 0;
      for (var i = 1; i < values.length; i++) {
        if (values[i] > values[best]) best = i;
      }
      return best;
    }

    // Persona from the busiest block of the day, not a single noisy hour.
    final blocks = <ListeningPersona, int>{};
    for (var h = 0; h < 24; h++) {
      final p = ListeningPersona.forHour(h);
      blocks[p] = (blocks[p] ?? 0) + hours[h];
    }
    final persona = blocks.entries.reduce((a, b) => b.value > a.value ? b : a).key;

    return WrappedRhythm._(hours, weekdays, argMax(hours), argMax(weekdays), persona);
  }

  int get maxHourMinutes => hours.fold(0, math.max);
}

extension WrappedReportX on WrappedReport {
  /// Best artwork for a track: its own cover, else the image of a matching top artist.
  String artworkFor(WrappedTrack track) {
    if (track.cover.isNotEmpty) return track.cover;
    for (final artist in topArtists) {
      if (artist.image.isNotEmpty && track.artist.toLowerCase().contains(artist.name.toLowerCase())) {
        return artist.image;
      }
    }
    return '';
  }

  int get peakMonth {
    var best = 0;
    for (var i = 1; i < monthlyMinutes.length; i++) {
      if (monthlyMinutes[i] > monthlyMinutes[best]) best = i;
    }
    return best + 1;
  }
}
