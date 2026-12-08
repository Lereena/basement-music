import 'dart:math' as math;
import 'dart:ui';

import 'package:basement_music/audio_player_handler.dart';
import 'package:basement_music/utils/image_url.dart';
import 'package:basement_music/widgets/wrapped/wrapped_theme.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Fades, slides and scales [child] in while [animation] moves through
/// [start]..[end] (fractions of the story's entrance timeline).
class Reveal extends StatelessWidget {
  const Reveal({
    super.key,
    required this.animation,
    required this.start,
    this.end,
    this.offset = const Offset(0, 28),
    this.scale = 1,
    this.curve = Curves.easeOutCubic,
    required this.child,
  });

  final Animation<double> animation;
  final double start;
  final double? end;
  final Offset offset;
  final double scale;
  final Curve curve;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final interval = CurvedAnimation(
      parent: animation,
      curve: Interval(start, end ?? math.min(1, start + 0.3), curve: curve),
    );
    return AnimatedBuilder(
      animation: interval,
      child: child,
      builder: (context, child) {
        final v = interval.value;
        return Opacity(
          opacity: v.clamp(0, 1),
          child: Transform.translate(
            offset: offset * (1 - v),
            child: Transform.scale(scale: lerpDouble(scale, 1, v), child: child),
          ),
        );
      },
    );
  }
}

/// A number that counts up from zero along an interval of [animation].
class CountUp extends StatelessWidget {
  const CountUp({
    super.key,
    required this.animation,
    required this.value,
    required this.style,
    this.start = 0,
    this.end = 0.6,
    this.prefix = '',
    this.suffix = '',
  });

  final Animation<double> animation;
  final num value;
  final TextStyle style;
  final double start;
  final double end;
  final String prefix;
  final String suffix;

  @override
  Widget build(BuildContext context) {
    final interval = CurvedAnimation(
      parent: animation,
      curve: Interval(start, end, curve: Curves.easeOutExpo),
    );
    return AnimatedBuilder(
      animation: interval,
      builder: (_, _) => Text(
        '$prefix${formatThousands(value * interval.value)}$suffix',
        style: style.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
        maxLines: 1,
        softWrap: false,
      ),
    );
  }
}

/// Slowly drifting colour blobs behind every story. Palette changes are
/// cross-faded, so moving between stories feels like one continuous canvas.
class WrappedBackground extends StatefulWidget {
  const WrappedBackground({super.key, required this.palette, required this.child});

  final WrappedPalette palette;
  final Widget child;

  @override
  State<WrappedBackground> createState() => _WrappedBackgroundState();
}

class _WrappedBackgroundState extends State<WrappedBackground> with SingleTickerProviderStateMixin {
  late final AnimationController _drift = AnimationController(vsync: this, duration: const Duration(seconds: 18))
    ..repeat();

  @override
  void dispose() {
    _drift.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<WrappedPalette>(
      tween: WrappedPaletteTween(begin: widget.palette, end: widget.palette),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeInOut,
      builder: (context, palette, child) => CustomPaint(
        painter: _BlobPainter(palette: palette, drift: _drift),
        child: child,
      ),
      child: widget.child,
    );
  }
}

class _BlobPainter extends CustomPainter {
  _BlobPainter({required this.palette, required this.drift}) : super(repaint: drift);

  final WrappedPalette palette;
  final Animation<double> drift;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = palette.base);

    final t = drift.value * 2 * math.pi;
    final r = size.longestSide;
    void blob(Color color, Offset center, double radius, double alpha) {
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [
              color.withValues(alpha: alpha),
              color.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: center, radius: radius)),
      );
    }

    blob(
      palette.blobA,
      Offset(size.width * (0.2 + 0.15 * math.sin(t)), size.height * (0.18 + 0.08 * math.cos(t * 2))),
      r * 0.62,
      0.95,
    );
    blob(
      palette.blobB,
      Offset(size.width * (0.85 + 0.12 * math.cos(t)), size.height * (0.55 + 0.12 * math.sin(t))),
      r * 0.55,
      0.85,
    );
    blob(
      palette.blobC,
      Offset(size.width * (0.35 + 0.2 * math.sin(t + 2)), size.height * (0.95 + 0.06 * math.cos(t + 1))),
      r * 0.5,
      0.9,
    );

    // Fine diagonal grain lines for a printed-poster texture.
    final grain = Paint()
      ..color = Colors.white.withValues(alpha: 0.035)
      ..strokeWidth = 1;
    for (var x = -size.height; x < size.width; x += 9) {
      canvas.drawLine(Offset(x, size.height), Offset(x + size.height, 0), grain);
    }
  }

  @override
  bool shouldRepaint(_BlobPainter old) => old.palette != palette;
}

/// Network artwork resolved against the server, with a gradient fallback.
class WrappedArtwork extends StatelessWidget {
  const WrappedArtwork({
    super.key,
    required this.path,
    this.version,
    required this.size,
    this.circle = false,
    this.radius = 12,
    this.fallbackIcon = Icons.music_note_rounded,
    this.colors = const [Color(0xFFE2553A), Color(0xFF8E3BEF)],
  });

  final String path;
  final String? version;
  final double size;
  final bool circle;
  final double radius;
  final IconData fallbackIcon;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    final fallback = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight),
      ),
      child: Center(
        child: Icon(fallbackIcon, size: size * 0.42, color: Colors.white.withValues(alpha: 0.9)),
      ),
    );

    Widget image = fallback;
    if (path.isNotEmpty && !path.startsWith('assets/')) {
      final baseUrl = context.read<AudioPlayerHandler>().appConfig.baseUrl;
      image = CachedNetworkImage(
        imageUrl: imageUrlWithVersion(path, baseUrl, version?.isEmpty ?? true ? null : version)!,
        fit: BoxFit.cover,
        fadeInDuration: const Duration(milliseconds: 250),
        placeholder: (_, _) => fallback,
        errorWidget: (_, _, _) => fallback,
      );
    }

    return SizedBox.square(
      dimension: size,
      child: circle ? ClipOval(child: image) : ClipRRect(borderRadius: BorderRadius.circular(radius), child: image),
    );
  }
}

/// A spinning record with the track artwork as its label.
class Vinyl extends StatelessWidget {
  const Vinyl({super.key, required this.spin, required this.size, required this.artwork, this.glow});

  final Animation<double> spin;
  final double size;
  final Widget artwork;
  final Color? glow;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(color: (glow ?? Colors.black).withValues(alpha: 0.55), blurRadius: size * 0.25, spreadRadius: 2),
        ],
      ),
      child: RotationTransition(
        turns: spin,
        child: CustomPaint(
          painter: _GroovesPainter(),
          child: Center(
            child: ClipOval(
              child: SizedBox.square(dimension: size * 0.46, child: artwork),
            ),
          ),
        ),
      ),
    );
  }
}

class _GroovesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = const SweepGradient(
          colors: [Color(0xFF111111), Color(0xFF2C2C2C), Color(0xFF111111), Color(0xFF262626), Color(0xFF111111)],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    final groove = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = Colors.white.withValues(alpha: 0.06);
    for (var gr = r * 0.26; gr < r * 0.97; gr += r * 0.035) {
      canvas.drawCircle(c, gr, groove);
    }
    // Specular sheen.
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r * 0.82),
      -2.4,
      0.9,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.3
        ..color = Colors.white.withValues(alpha: 0.05),
    );
    canvas.drawCircle(c, r * 0.035, Paint()..color = const Color(0xFF0A0A0A));
  }

  @override
  bool shouldRepaint(_GroovesPainter oldDelegate) => false;
}

/// Concentric rings radiating out from behind [child] like a beat.
class PulseRings extends StatelessWidget {
  const PulseRings({super.key, required this.pulse, required this.color, required this.size, required this.child});

  final Animation<double> pulse;
  final Color color;
  final double size;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size * 1.6,
      child: Stack(
        alignment: Alignment.center,
        children: [
          for (var i = 0; i < 3; i++)
            AnimatedBuilder(
              animation: pulse,
              builder: (_, _) {
                final p = (pulse.value + i / 3) % 1;
                return Container(
                  width: size * (1 + 0.6 * p),
                  height: size * (1 + 0.6 * p),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: color.withValues(alpha: (1 - p) * 0.7), width: 2.5),
                  ),
                );
              },
            ),
          child,
        ],
      ),
    );
  }
}

/// Little bouncing bars for the "now playing" chip.
class EqualizerBars extends StatelessWidget {
  const EqualizerBars({super.key, required this.animation, required this.color, this.playing = true});

  final Animation<double> animation;
  final Color color;
  final bool playing;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (_, _) => Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < 4; i++)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 1),
              width: 3,
              height: playing ? 4 + 10 * (0.5 + 0.5 * math.sin(animation.value * 2 * math.pi * 3 + i * 1.7)).abs() : 4,
              decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
            ),
        ],
      ),
    );
  }
}

/// Frosted panel used for lists and cards on top of the colour blobs.
class GlassPanel extends StatelessWidget {
  const GlassPanel({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.radius = 22});

  final Widget child;
  final EdgeInsets padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Text that shimmers with a moving highlight band.
class ShimmerText extends StatelessWidget {
  const ShimmerText(this.text, {super.key, required this.animation, required this.style, required this.colors});

  final String text;
  final Animation<double> animation;
  final TextStyle style;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (_, child) => ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (bounds) {
          final dx = bounds.width * (animation.value * 3 - 1);
          return LinearGradient(
            colors: colors,
            stops: const [0.0, 0.5, 1.0],
            transform: _SlideGradient(dx),
          ).createShader(bounds);
        },
        child: child,
      ),
      child: Text(text, style: style),
    );
  }
}

class _SlideGradient extends GradientTransform {
  const _SlideGradient(this.dx);

  final double dx;

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) => Matrix4.translationValues(dx, 0, 0);
}
