import 'dart:math' as math;

import 'package:basement_music/models/wrapped.dart';
import 'package:basement_music/widgets/wrapped/wrapped_theme.dart';
import 'package:basement_music/widgets/wrapped/wrapped_widgets.dart';
import 'package:flutter/material.dart';

/// Everything a story screen needs to render and animate itself.
class WrappedStoryContext {
  const WrappedStoryContext({
    required this.report,
    required this.palette,
    required this.entrance,
    required this.loop,
    required this.spin,
    required this.scale,
    required this.onReplay,
    required this.onClose,
  });

  final WrappedReport report;
  final WrappedPalette palette;

  /// 0→1 once per story visit; drives staggered reveals.
  final Animation<double> entrance;

  /// Repeating 0→1, for pulses and shimmer.
  final Animation<double> loop;

  /// Repeating 0→1, slow, for spinning records.
  final Animation<double> spin;

  /// Typography scale relative to a 390pt-wide phone.
  final double scale;
  final VoidCallback onReplay;
  final VoidCallback onClose;

  double s(double v) => v * scale;
}

/// One screen in the Wrapped sequence.
class WrappedStory {
  const WrappedStory({
    required this.id,
    required this.palette,
    required this.builder,
    this.soundtrack,
    this.soundtrackCaption = '',
    this.duration = const Duration(seconds: 10),
  });

  final String id;
  final WrappedPalette palette;
  final Widget Function(WrappedStoryContext) builder;
  final WrappedTrack? soundtrack;
  final String soundtrackCaption;
  final Duration duration;
}

List<WrappedStory> buildWrappedStories(WrappedReport report) {
  final tracks = report.topTracks;
  WrappedTrack? trackAt(int i) => tracks.isEmpty ? null : tracks[math.min(i, tracks.length - 1)];
  final topArtist = report.topArtists.isEmpty ? null : report.topArtists.first;
  final gem = report.community.hiddenGem;

  return [
    WrappedStory(
      id: 'intro',
      palette: WrappedPalette.ember,
      soundtrack: report.firstListen?.track ?? trackAt(0),
      soundtrackCaption: report.firstListen != null ? 'Where it all began' : 'Your year starts here',
      builder: (c) => _IntroStory(c),
    ),
    if (topArtist != null)
      WrappedStory(
        id: 'artist',
        palette: WrappedPalette.sage,
        soundtrack: topArtist.topTrack ?? trackAt(0),
        soundtrackCaption: '${topArtist.name} on repeat',
        builder: (c) => _TopArtistStory(c),
      ),
    if (tracks.isNotEmpty)
      WrappedStory(
        id: 'tracks',
        palette: WrappedPalette.rose,
        soundtrack: trackAt(0),
        soundtrackCaption: 'Your song of the year',
        builder: (c) => _TopTracksStory(c),
      ),
    WrappedStory(
      id: 'rhythm',
      palette: WrappedPalette.midnight,
      soundtrack: report.onRepeat?.track ?? trackAt(2),
      soundtrackCaption: report.onRepeat != null
          ? 'On repeat on ${formatDay(report.onRepeat!.at)}'
          : 'Still on rotation',
      builder: (c) => _RhythmStory(c),
    ),
    WrappedStory(
      id: 'community',
      palette: WrappedPalette.gold,
      soundtrack: gem?.track ?? trackAt(1),
      soundtrackCaption: gem != null ? 'Your hidden gem' : 'Shared with the Basement',
      builder: (c) => _CommunityStory(c),
    ),
    WrappedStory(
      id: 'summary',
      palette: WrappedPalette.damask,
      soundtrack: trackAt(1),
      soundtrackCaption: 'Taking you out with',
      duration: const Duration(seconds: 14),
      builder: (c) => _SummaryStory(c),
    ),
  ];
}

// ─── 1. Intro: the year in minutes ──────────────────────────────────────────

class _IntroStory extends StatelessWidget {
  const _IntroStory(this.c);

  final WrappedStoryContext c;

  @override
  Widget build(BuildContext context) {
    final r = c.report;
    final year = '${r.year}';
    final first = r.firstListen;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Reveal(
          animation: c.entrance,
          start: 0,
          child: Text('BASEMENT WRAPPED', style: WrappedText.eyebrow()),
        ),
        SizedBox(height: c.s(6)),
        Row(
          children: [
            for (var i = 0; i < year.length; i++)
              Reveal(
                animation: c.entrance,
                start: 0.03 + i * 0.05,
                end: 0.3 + i * 0.05,
                offset: Offset(0, c.s(70)),
                scale: 0.4,
                curve: Curves.easeOutBack,
                child: ShimmerText(
                  year[i],
                  animation: c.loop,
                  style: WrappedText.display(c.s(108)),
                  colors: [Colors.white, c.palette.accent, Colors.white],
                ),
              ),
          ],
        ),
        Reveal(
          animation: c.entrance,
          start: 0.2,
          child: Text('Your year in music,\nunwrapped.', style: WrappedText.title(c.s(26))),
        ),
        const Spacer(),
        Reveal(
          animation: c.entrance,
          start: 0.32,
          child: Text('YOU LISTENED FOR', style: WrappedText.eyebrow(color: c.palette.accent)),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: CountUp(
            animation: c.entrance,
            value: r.totalMinutes,
            start: 0.34,
            end: 0.75,
            style: WrappedText.display(c.s(84)),
          ),
        ),
        Reveal(
          animation: c.entrance,
          start: 0.42,
          child: Text('minutes — ${_equivalent(r.totalMinutes)}', style: WrappedText.title(c.s(18))),
        ),
        SizedBox(height: c.s(18)),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (i, label) in [
              '${formatThousands(r.listens)} plays',
              '${formatThousands(r.distinctTracks)} songs',
              '${r.activeDays} days with music',
            ].indexed)
              Reveal(
                animation: c.entrance,
                start: 0.55 + i * 0.06,
                scale: 0.7,
                curve: Curves.easeOutBack,
                child: _Chip(label: label, color: Colors.white.withValues(alpha: 0.18)),
              ),
          ],
        ),
        const Spacer(),
        if (first != null)
          Reveal(
            animation: c.entrance,
            start: 0.72,
            child: GlassPanel(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  WrappedArtwork(
                    path: r.artworkFor(first.track),
                    version: first.track.updatedAt,
                    size: c.s(48),
                    radius: 10,
                    colors: [c.palette.blobA, c.palette.blobB],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('It all started on ${formatDay(first.at.toLocal())} with', style: WrappedText.body(12)),
                        Text(
                          first.track.title,
                          style: WrappedText.title(c.s(16)),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          first.track.artist,
                          style: WrappedText.body(13, color: Colors.white70),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  String _equivalent(int minutes) {
    if (minutes >= 1440) return "that's ${(minutes / 1440).toStringAsFixed(1)} days of nonstop sound";
    if (minutes >= 120) return "that's ${(minutes / 60).toStringAsFixed(1)} hours of pure sound";
    return 'and every one of them counted';
  }
}

// ─── 2. Top artist ──────────────────────────────────────────────────────────

class _TopArtistStory extends StatelessWidget {
  const _TopArtistStory(this.c);

  final WrappedStoryContext c;

  @override
  Widget build(BuildContext context) {
    final r = c.report;
    final top = r.topArtists.first;
    final rest = r.topArtists.skip(1).take(4).toList();
    final fans = r.community.topArtistFans;
    final avatar = c.s(150);

    return Column(
      children: [
        Reveal(
          animation: c.entrance,
          start: 0,
          child: Text('YOUR TOP ARTIST', style: WrappedText.eyebrow(color: c.palette.accent)),
        ),
        SizedBox(height: c.s(4)),
        Reveal(
          animation: c.entrance,
          start: 0.04,
          end: 0.4,
          scale: 0.3,
          offset: Offset.zero,
          curve: Curves.elasticOut,
          child: PulseRings(
            pulse: c.loop,
            color: c.palette.accent,
            size: avatar,
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: c.palette.blobA.withValues(alpha: 0.8), blurRadius: 40)],
              ),
              child: WrappedArtwork(
                path: top.image,
                version: top.updatedAt,
                size: avatar,
                circle: true,
                fallbackIcon: Icons.person_rounded,
                colors: [c.palette.blobA, c.palette.blobC],
              ),
            ),
          ),
        ),
        Reveal(
          animation: c.entrance,
          start: 0.22,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(top.name, style: WrappedText.display(c.s(48)), maxLines: 1),
          ),
        ),
        SizedBox(height: c.s(6)),
        Reveal(
          animation: c.entrance,
          start: 0.3,
          child: Text(
            '${formatThousands(top.minutes)} minutes together · ${top.plays} plays',
            style: WrappedText.title(c.s(16), color: c.palette.accent),
            textAlign: TextAlign.center,
          ),
        ),
        SizedBox(height: c.s(4)),
        Reveal(
          animation: c.entrance,
          start: 0.36,
          child: Text(
            fans > 0
                ? 'You and $fans other listener${fans == 1 ? '' : 's'} kept them on repeat'
                : r.community.listeners > 1
                ? 'Nobody else in the Basement played them like you'
                : 'The headliner of your year',
            style: WrappedText.body(c.s(14), color: Colors.white70),
            textAlign: TextAlign.center,
          ),
        ),
        const Spacer(),
        if (rest.isNotEmpty)
          GlassPanel(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
            child: Column(
              children: [
                for (final (i, artist) in rest.indexed)
                  Reveal(
                    animation: c.entrance,
                    start: 0.48 + i * 0.07,
                    offset: Offset(c.s(60), 0),
                    child: _RankRow(
                      rank: i + 2,
                      leading: WrappedArtwork(
                        path: artist.image,
                        version: artist.updatedAt,
                        size: 36,
                        circle: true,
                        fallbackIcon: Icons.person_rounded,
                        colors: [c.palette.blobC, c.palette.blobB],
                      ),
                      title: artist.name,
                      trailing: '${formatThousands(artist.minutes)} min',
                      accent: c.palette.accent,
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

// ─── 3. Top tracks ──────────────────────────────────────────────────────────

class _TopTracksStory extends StatelessWidget {
  const _TopTracksStory(this.c);

  final WrappedStoryContext c;

  @override
  Widget build(BuildContext context) {
    final r = c.report;
    final top = r.topTracks.first;
    final rest = r.topTracks.skip(1).take(4).toList();

    return Column(
      children: [
        Reveal(
          animation: c.entrance,
          start: 0,
          child: Text('YOUR SONG OF THE YEAR', style: WrappedText.eyebrow(color: c.palette.accent)),
        ),
        SizedBox(height: c.s(14)),
        // The record takes whatever height is left so the screen never has a
        // dead gap, capped so it doesn't dwarf the title on tall layouts.
        Expanded(
          child: LayoutBuilder(
            builder: (_, box) {
              final vinyl = math.min(box.maxHeight, math.min(box.maxWidth * 0.8, c.s(290)));
              return Center(
                child: AnimatedBuilder(
                  animation: c.entrance,
                  builder: (_, child) {
                    final v = Curves.easeOutCubic.transform((c.entrance.value / 0.4).clamp(0, 1));
                    // The record rolls in from the side and settles.
                    return Opacity(
                      opacity: v,
                      child: Transform.translate(
                        offset: Offset((1 - v) * -c.s(260), 0),
                        child: Transform.rotate(angle: (1 - v) * -math.pi, child: child),
                      ),
                    );
                  },
                  child: Vinyl(
                    spin: c.spin,
                    size: vinyl,
                    glow: c.palette.blobA,
                    artwork: WrappedArtwork(
                      path: r.artworkFor(top),
                      version: top.updatedAt,
                      size: vinyl * 0.46,
                      radius: 0,
                      colors: [c.palette.blobA, c.palette.blobB],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        SizedBox(height: c.s(16)),
        Reveal(
          animation: c.entrance,
          start: 0.25,
          child: Text(
            top.title,
            style: WrappedText.display(c.s(34)),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        SizedBox(height: c.s(4)),
        Reveal(
          animation: c.entrance,
          start: 0.3,
          child: Text(
            top.artist,
            style: WrappedText.title(c.s(16), color: Colors.white70),
            textAlign: TextAlign.center,
          ),
        ),
        SizedBox(height: c.s(12)),
        Reveal(
          animation: c.entrance,
          start: 0.38,
          scale: 0.4,
          offset: Offset.zero,
          curve: Curves.elasticOut,
          end: 0.75,
          child: _Chip(
            label: 'Played ${top.plays} times · ${formatThousands(top.minutes)} min',
            color: c.palette.accent,
            textColor: c.palette.base,
          ),
        ),
        SizedBox(height: c.s(18)),
        if (rest.isNotEmpty)
          GlassPanel(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
            child: Column(
              children: [
                for (final (i, track) in rest.indexed)
                  Reveal(
                    animation: c.entrance,
                    start: 0.5 + i * 0.07,
                    offset: Offset(c.s(60), 0),
                    child: _RankRow(
                      rank: i + 2,
                      leading: WrappedArtwork(
                        path: r.artworkFor(track),
                        version: track.updatedAt,
                        size: 36,
                        radius: 8,
                        colors: [c.palette.blobB, c.palette.blobC],
                      ),
                      title: track.title,
                      subtitle: track.artist,
                      trailing: '×${track.plays}',
                      accent: c.palette.accent,
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

// ─── 4. Listening rhythm ────────────────────────────────────────────────────

class _RhythmStory extends StatelessWidget {
  const _RhythmStory(this.c);

  final WrappedStoryContext c;

  @override
  Widget build(BuildContext context) {
    final r = c.report;
    final rhythm = WrappedRhythm.from(r);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Reveal(
          animation: c.entrance,
          start: 0,
          child: Text('YOUR LISTENING RHYTHM', style: WrappedText.eyebrow(color: c.palette.accent)),
        ),
        SizedBox(height: c.s(6)),
        Reveal(
          animation: c.entrance,
          start: 0.05,
          child: Row(
            children: [
              Icon(rhythm.persona.icon, color: c.palette.accent, size: c.s(36)),
              SizedBox(width: c.s(10)),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(rhythm.persona.title, style: WrappedText.display(c.s(40))),
                ),
              ),
            ],
          ),
        ),
        Reveal(
          animation: c.entrance,
          start: 0.1,
          child: Text(rhythm.persona.tagline, style: WrappedText.body(c.s(15), color: Colors.white70)),
        ),
        // The dial takes all the room left between the header and the tiles.
        Expanded(
          child: LayoutBuilder(
            builder: (_, box) {
              final clock = math.max(0.0, math.min(math.min(box.maxHeight - c.s(20), box.maxWidth), c.s(340)));
              // Keep the peak-hour text inside the ring of 12a/6a/12p/6p labels
              // (see _ClockPainter: labels sit at 78% of the 44% inner radius).
              final labelRadius = clock / 2 * _ClockPainter.innerRatio * _ClockPainter.labelRatio;
              return Center(
                child: Reveal(
                  animation: c.entrance,
                  start: 0.12,
                  end: 0.5,
                  scale: 0.6,
                  offset: Offset.zero,
                  child: SizedBox.square(
                    dimension: clock,
                    child: AnimatedBuilder(
                      animation: c.entrance,
                      builder: (_, _) => CustomPaint(
                        painter: _ClockPainter(
                          hours: rhythm.hours,
                          peak: rhythm.peakHour,
                          progress: Curves.easeOutCubic.transform(((c.entrance.value - 0.15) / 0.45).clamp(0, 1)),
                          color: Colors.white,
                          accent: c.palette.accent,
                        ),
                        child: Center(
                          child: SizedBox(
                            width: math.max(0, 2 * (labelRadius - 14)),
                            height: math.max(0, 2 * (labelRadius - 10)),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(formatHour(rhythm.peakHour), style: WrappedText.display(c.s(30))),
                                  Text('PEAK HOUR', style: WrappedText.eyebrow().copyWith(fontSize: 10)),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        Row(
          children: [
            Expanded(
              child: Reveal(
                animation: c.entrance,
                start: 0.45,
                child: _StatTile(label: 'Busiest day', value: weekdayNames[rhythm.peakWeekday], scale: c.scale),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Reveal(
                animation: c.entrance,
                start: 0.5,
                child: _StatTile(
                  label: 'Longest streak',
                  value: '${r.longestStreak} day${r.longestStreak == 1 ? '' : 's'}',
                  scale: c.scale,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: c.s(12)),
        Reveal(
          animation: c.entrance,
          start: 0.55,
          child: GlassPanel(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Biggest month: ${longMonth(r.peakMonth)}', style: WrappedText.title(c.s(14))),
                const SizedBox(height: 10),
                SizedBox(
                  height: c.s(52),
                  child: AnimatedBuilder(
                    animation: c.entrance,
                    builder: (_, _) => _MonthBars(
                      minutes: r.monthlyMinutes,
                      peak: r.peakMonth - 1,
                      progress: Curves.easeOutCubic.transform(((c.entrance.value - 0.58) / 0.3).clamp(0, 1)),
                      accent: c.palette.accent,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (r.onRepeat != null) ...[
          SizedBox(height: c.s(10)),
          Reveal(
            animation: c.entrance,
            start: 0.68,
            child: Text.rich(
              TextSpan(
                children: [
                  const TextSpan(text: 'On '),
                  TextSpan(
                    text: formatDay(r.onRepeat!.at),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  const TextSpan(text: ' you played '),
                  TextSpan(
                    text: r.onRepeat!.track.title,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  TextSpan(text: ' ${r.onRepeat!.plays} times. No regrets.'),
                ],
              ),
              style: WrappedText.body(c.s(13), color: Colors.white.withValues(alpha: 0.85)),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ],
    );
  }
}

class _ClockPainter extends CustomPainter {
  _ClockPainter({
    required this.hours,
    required this.peak,
    required this.progress,
    required this.color,
    required this.accent,
  });

  final List<int> hours;
  final int peak;
  final double progress;
  final Color color;
  final Color accent;

  static const innerRatio = 0.44;
  static const labelRatio = 0.78;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final outer = size.shortestSide / 2;
    final inner = outer * innerRatio;
    final maxMinutes = math.max(1, hours.fold<int>(0, math.max));

    // Soft glow and a frosted face behind the dial.
    canvas.drawCircle(
      c,
      outer,
      Paint()
        ..shader = RadialGradient(
          colors: [
            accent.withValues(alpha: 0.35 * progress),
            accent.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: c, radius: outer)),
    );
    canvas.drawCircle(c, inner * 0.94, Paint()..color = Colors.white.withValues(alpha: 0.08));
    canvas.drawCircle(
      c,
      inner * 0.94,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = color.withValues(alpha: 0.3),
    );

    for (var h = 0; h < 24; h++) {
      // Each bar grows in turn, sweeping round the clock.
      final local = ((progress * 1.6) - h / 24 * 0.6).clamp(0.0, 1.0);
      // Square root keeps quieter hours visible next to the peak.
      final value = math.sqrt(hours[h] / maxMinutes);
      final length = (outer - inner - 8) * (0.1 + 0.9 * value) * local;
      final angle = -math.pi / 2 + h / 24 * 2 * math.pi;
      final dir = Offset(math.cos(angle), math.sin(angle));
      final isPeak = h == peak;
      canvas.drawLine(
        c + dir * inner,
        c + dir * (inner + length),
        Paint()
          ..strokeWidth = isPeak ? 11 : 7
          ..strokeCap = StrokeCap.round
          ..color = isPeak ? accent : color.withValues(alpha: 0.35 + 0.55 * value),
      );
    }

    final labelStyle = TextStyle(color: color.withValues(alpha: 0.7), fontSize: 10, fontWeight: FontWeight.w700);
    for (final h in [0, 6, 12, 18]) {
      final angle = -math.pi / 2 + h / 24 * 2 * math.pi;
      final tp = TextPainter(
        text: TextSpan(text: h == 0 ? '12a' : (h == 12 ? '12p' : (h < 12 ? '${h}a' : '${h - 12}p')), style: labelStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      final pos = c + Offset(math.cos(angle), math.sin(angle)) * (inner * labelRatio);
      tp.paint(canvas, pos - Offset(tp.width / 2, tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(_ClockPainter old) => old.progress != progress || old.accent != accent;
}

class _MonthBars extends StatelessWidget {
  const _MonthBars({required this.minutes, required this.peak, required this.progress, required this.accent});

  final List<int> minutes;
  final int peak;
  final double progress;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final maxMinutes = math.max(1, minutes.fold<int>(0, math.max));
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var i = 0; i < 12; i++)
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Flexible(
                  child: FractionallySizedBox(
                    heightFactor: math.max(0.06, minutes[i] / maxMinutes) * progress,
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 2.5),
                      decoration: BoxDecoration(
                        color: i == peak ? accent : Colors.white.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  shortMonth(i + 1)[0],
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: Colors.white.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

// ─── 5. You vs. the Basement ────────────────────────────────────────────────

class _CommunityStory extends StatelessWidget {
  const _CommunityStory(this.c);

  final WrappedStoryContext c;

  @override
  Widget build(BuildContext context) {
    final r = c.report;
    final cm = r.community;
    final solo = cm.listeners <= 1;
    final gem = cm.hiddenGem;
    final ratio = cm.avgMinutes > 0 ? r.totalMinutes / cm.avgMinutes : 1.0;
    final maxMinutes = math.max(r.totalMinutes, cm.avgMinutes).toDouble();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Reveal(
          animation: c.entrance,
          start: 0,
          child: Text('YOU VS. THE BASEMENT', style: WrappedText.eyebrow(color: c.palette.accent)),
        ),
        SizedBox(height: c.s(4)),
        Reveal(
          animation: c.entrance,
          start: 0.04,
          end: 0.45,
          offset: Offset(0, c.s(40)),
          scale: 0.5,
          curve: Curves.easeOutBack,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: solo
                ? Text('#1', style: WrappedText.display(c.s(96), color: c.palette.accent))
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text('Top ', style: WrappedText.display(c.s(56))),
                      CountUp(
                        animation: c.entrance,
                        value: cm.topPercent,
                        start: 0.05,
                        end: 0.45,
                        suffix: '%',
                        style: WrappedText.display(c.s(96), color: c.palette.accent),
                      ),
                    ],
                  ),
          ),
        ),
        Reveal(
          animation: c.entrance,
          start: 0.16,
          child: Text(
            solo
                ? 'The one and only Basement listener this year.'
                : 'of ${cm.listeners} Basement listeners — you out-listened ${cm.beatPercent}% of them.',
            style: WrappedText.title(c.s(17)),
          ),
        ),
        SizedBox(height: c.s(18)),
        if (!solo)
          Reveal(
            animation: c.entrance,
            start: 0.26,
            child: GlassPanel(
              padding: const EdgeInsets.all(14),
              child: AnimatedBuilder(
                animation: c.entrance,
                builder: (_, _) {
                  final p = Curves.easeOutCubic.transform(((c.entrance.value - 0.3) / 0.35).clamp(0, 1));
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _CompareBar(
                        label: 'You',
                        minutes: r.totalMinutes,
                        fraction: r.totalMinutes / maxMinutes * p,
                        color: c.palette.accent,
                      ),
                      const SizedBox(height: 10),
                      _CompareBar(
                        label: 'Basement average',
                        minutes: cm.avgMinutes,
                        fraction: cm.avgMinutes / maxMinutes * p,
                        color: Colors.white.withValues(alpha: 0.55),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        ratio >= 1.15
                            ? "That's ${ratio.toStringAsFixed(1)}× the average listener."
                            : ratio <= 0.85
                            ? 'Quality over quantity — every minute picked with care.'
                            : 'Right in the heart of the Basement.',
                        style: WrappedText.body(c.s(13), color: Colors.white.withValues(alpha: 0.85)),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        Expanded(
          child: Center(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (cm.tasteMatch != null) ...[
                  Reveal(
                    animation: c.entrance,
                    start: 0.45,
                    child: _TasteGauge(
                      entrance: c.entrance,
                      value: cm.tasteMatch! / 100,
                      size: c.s(120),
                      accent: c.palette.accent,
                    ),
                  ),
                  SizedBox(width: c.s(16)),
                ],
                Expanded(
                  child: Reveal(
                    animation: c.entrance,
                    start: 0.5,
                    child: Text(
                      cm.tasteMatch == null
                          ? _communityLine(cm, r)
                          : '${cm.tasteMatch}% in tune with the rest of the Basement. ${_communityLine(cm, r)}',
                      style: WrappedText.body(c.s(15), weight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (gem != null) ...[
          SizedBox(height: c.s(14)),
          Reveal(
            animation: c.entrance,
            start: 0.62,
            offset: Offset(0, c.s(50)),
            child: GlassPanel(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      WrappedArtwork(
                        path: r.artworkFor(gem.track),
                        version: gem.track.updatedAt,
                        size: c.s(56),
                        radius: 12,
                        colors: [c.palette.blobA, c.palette.blobC],
                      ),
                      Positioned(
                        right: -6,
                        top: -6,
                        child: AnimatedBuilder(
                          animation: c.loop,
                          builder: (_, child) =>
                              Transform.rotate(angle: math.sin(c.loop.value * 2 * math.pi) * 0.25, child: child),
                          child: Icon(Icons.diamond_rounded, color: c.palette.accent, size: 22),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'YOUR HIDDEN GEM',
                          style: WrappedText.eyebrow(color: c.palette.accent).copyWith(fontSize: 10),
                        ),
                        Text(
                          gem.track.title,
                          style: WrappedText.title(c.s(16)),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          gem.otherListeners == 0
                              ? (solo
                                    ? 'Played ${gem.track.plays} times'
                                    : 'Nobody else played it. ${gem.track.plays} plays, all yours.')
                              : 'Only ${gem.otherListeners} other${gem.otherListeners == 1 ? '' : 's'} found it',
                          style: WrappedText.body(12, color: Colors.white70),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  String _communityLine(WrappedCommunity cm, WrappedReport r) {
    final mine = r.topArtists.isEmpty ? null : r.topArtists.first;
    final theirs = cm.topArtist;
    if (theirs == null) return '';
    if (mine != null && (mine.id.isNotEmpty ? mine.id == theirs.id : mine.name == theirs.name)) {
      return 'You and the Basement agree: ${theirs.name} ruled the year.';
    }
    return 'The Basement crowned ${theirs.name}; you went your own way.';
  }
}

class _CompareBar extends StatelessWidget {
  const _CompareBar({required this.label, required this.minutes, required this.fraction, required this.color});

  final String label;
  final int minutes;
  final double fraction;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(label, style: WrappedText.body(12, weight: FontWeight.w700)),
            const Spacer(),
            Text('${formatThousands(minutes)} min', style: WrappedText.body(12, weight: FontWeight.w700)),
          ],
        ),
        const SizedBox(height: 4),
        Container(
          height: 12,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(6),
          ),
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: fraction.clamp(0.02, 1),
            child: Container(
              decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(6)),
            ),
          ),
        ),
      ],
    );
  }
}

class _TasteGauge extends StatelessWidget {
  const _TasteGauge({required this.entrance, required this.value, required this.size, required this.accent});

  final Animation<double> entrance;
  final double value;
  final double size;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: entrance,
      builder: (_, _) {
        final p = Curves.easeOutCubic.transform(((entrance.value - 0.48) / 0.35).clamp(0, 1));
        return SizedBox.square(
          dimension: size,
          child: CustomPaint(
            painter: _GaugePainter(value: value * p, accent: accent),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('${(value * 100 * p).round()}%', style: WrappedText.display(size * 0.26)),
                  Text('TASTE MATCH', style: WrappedText.eyebrow().copyWith(fontSize: size * 0.075, letterSpacing: 1)),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _GaugePainter extends CustomPainter {
  _GaugePainter({required this.value, required this.accent});

  final double value;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(6);
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: 0.18);
    canvas.drawArc(rect, -math.pi / 2, 2 * math.pi, false, track);
    canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * value, false, track..color = accent);
  }

  @override
  bool shouldRepaint(_GaugePainter old) => old.value != value;
}

// ─── 6. Summary poster ──────────────────────────────────────────────────────

class _SummaryStory extends StatelessWidget {
  const _SummaryStory(this.c);

  final WrappedStoryContext c;

  @override
  Widget build(BuildContext context) {
    final r = c.report;
    final rhythm = WrappedRhythm.from(r);
    final top = r.topArtists.isEmpty ? null : r.topArtists.first;

    return Column(
      children: [
        Expanded(
          child: Reveal(
            animation: c.entrance,
            start: 0,
            end: 0.35,
            offset: Offset(0, c.s(80)),
            scale: 0.85,
            child: GlassPanel(
              radius: 28,
              padding: EdgeInsets.all(c.s(18)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (top != null)
                        PulseRings(
                          pulse: c.loop,
                          color: c.palette.accent.withValues(alpha: 0.6),
                          size: c.s(58),
                          child: WrappedArtwork(
                            path: top.image,
                            version: top.updatedAt,
                            size: c.s(58),
                            circle: true,
                            fallbackIcon: Icons.person_rounded,
                            colors: [c.palette.blobA, c.palette.blobB],
                          ),
                        ),
                      SizedBox(width: c.s(8)),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('BASEMENT WRAPPED', style: WrappedText.eyebrow(color: c.palette.accent)),
                            ShimmerText(
                              '${r.year}',
                              animation: c.loop,
                              style: WrappedText.display(c.s(48)),
                              colors: [Colors.white, c.palette.accent, Colors.white],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _SummaryList(
                          c: c,
                          title: 'Top artists',
                          items: [for (final a in r.topArtists) a.name],
                          start: 0.25,
                        ),
                      ),
                      SizedBox(width: c.s(12)),
                      Expanded(
                        child: _SummaryList(
                          c: c,
                          title: 'Top songs',
                          items: [for (final t in r.topTracks) t.title],
                          start: 0.32,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  if (r.topTracks.isNotEmpty)
                    Reveal(
                      animation: c.entrance,
                      start: 0.42,
                      offset: Offset(c.s(-40), 0),
                      child: Container(
                        padding: EdgeInsets.all(c.s(10)),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Row(
                          children: [
                            Vinyl(
                              spin: c.spin,
                              size: c.s(56),
                              glow: c.palette.blobA,
                              artwork: WrappedArtwork(
                                path: r.artworkFor(r.topTracks.first),
                                version: r.topTracks.first.updatedAt,
                                size: c.s(26),
                                radius: 0,
                                colors: [c.palette.blobA, c.palette.blobB],
                              ),
                            ),
                            SizedBox(width: c.s(12)),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'SONG OF THE YEAR',
                                    style: WrappedText.eyebrow(color: c.palette.accent).copyWith(fontSize: 9.5),
                                  ),
                                  Text(
                                    r.topTracks.first.title,
                                    style: WrappedText.title(c.s(17)),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    '${r.topTracks.first.artist} · ${r.topTracks.first.plays} plays',
                                    style: WrappedText.body(c.s(12.5), color: Colors.white70),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const Spacer(),
                  Divider(color: Colors.white.withValues(alpha: 0.2), height: c.s(20)),
                  Reveal(
                    animation: c.entrance,
                    start: 0.5,
                    child: Row(
                      children: [
                        Expanded(
                          child: _SummaryStat(
                            label: 'Minutes',
                            child: CountUp(
                              animation: c.entrance,
                              value: r.totalMinutes,
                              start: 0.5,
                              end: 0.85,
                              style: WrappedText.display(c.s(26)),
                            ),
                          ),
                        ),
                        Expanded(
                          child: _SummaryStat(
                            label: 'Vibe',
                            child: Text(
                              rhythm.persona.title,
                              style: WrappedText.title(c.s(15)),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        Expanded(
                          child: _SummaryStat(
                            label: 'Rank',
                            child: Text(
                              r.community.listeners <= 1 ? '#1' : 'Top ${r.community.topPercent}%',
                              style: WrappedText.display(c.s(24)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        SizedBox(height: c.s(14)),
        Reveal(
          animation: c.entrance,
          start: 0.6,
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: c.onReplay,
                  icon: const Icon(Icons.replay_rounded),
                  label: const Text('Watch again'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white54, width: 1.5),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: const StadiumBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: c.onClose,
                  icon: const Icon(Icons.favorite_rounded),
                  label: const Text('Done'),
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: c.palette.base,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: const StadiumBorder(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SummaryList extends StatelessWidget {
  const _SummaryList({required this.c, required this.title, required this.items, required this.start});

  final WrappedStoryContext c;
  final String title;
  final List<String> items;
  final double start;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title.toUpperCase(), style: WrappedText.eyebrow().copyWith(fontSize: 10)),
        SizedBox(height: c.s(6)),
        for (final (i, item) in items.take(5).indexed)
          Reveal(
            animation: c.entrance,
            start: start + i * 0.05,
            offset: Offset(0, c.s(14)),
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: c.s(4)),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: c.s(18),
                    child: Text('${i + 1}', style: WrappedText.title(c.s(15), color: c.palette.accent)),
                  ),
                  Expanded(
                    child: Text(
                      item,
                      style: WrappedText.body(c.s(15), weight: i == 0 ? FontWeight.w800 : FontWeight.w600),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _SummaryStat extends StatelessWidget {
  const _SummaryStat({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label.toUpperCase(), style: WrappedText.eyebrow().copyWith(fontSize: 9.5, letterSpacing: 1.4)),
        const SizedBox(height: 2),
        FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: child),
      ],
    );
  }
}

// ─── Shared bits ────────────────────────────────────────────────────────────

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.color, this.textColor = Colors.white});

  final String label;
  final Color color;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(999)),
      child: Text(
        label,
        style: WrappedText.body(13, color: textColor, weight: FontWeight.w800),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.label, required this.value, required this.scale});

  final String label;
  final String value;
  final double scale;

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      radius: 18,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label.toUpperCase(), style: WrappedText.eyebrow().copyWith(fontSize: 9.5, letterSpacing: 1.4)),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: WrappedText.title(20 * scale)),
          ),
        ],
      ),
    );
  }
}

class _RankRow extends StatelessWidget {
  const _RankRow({
    required this.rank,
    required this.leading,
    required this.title,
    this.subtitle,
    required this.trailing,
    required this.accent,
  });

  final int rank;
  final Widget leading;
  final String title;
  final String? subtitle;
  final String trailing;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          SizedBox(
            width: 22,
            child: Text('$rank', style: WrappedText.title(16, color: accent)),
          ),
          leading,
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: WrappedText.title(14), maxLines: 2, overflow: TextOverflow.ellipsis),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: WrappedText.body(12, color: Colors.white70),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            trailing,
            style: WrappedText.body(12, weight: FontWeight.w700, color: Colors.white70),
          ),
        ],
      ),
    );
  }
}
