import 'dart:math' as math;

import 'package:basement_music/bloc/wrapped_cubit/wrapped_cubit.dart';
import 'package:basement_music/theme/theme.dart';
import 'package:basement_music/widgets/wrapped/wrapped_overlay.dart';
import 'package:basement_music/widgets/wrapped/wrapped_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Opens the current user's Wrapped and hides the home banner.
Future<void> openMyWrapped(BuildContext context) async {
  final cubit = context.read<WrappedCubit>();
  final report = cubit.state.report;
  if (report == null) return;
  cubit.markSeen();
  await showWrapped(context, report);
}

/// "See Your Music Year" banner on top of the home screen, shown while the
/// admin's Wrapped campaign is live and until the user opens it.
class WrappedBanner extends StatelessWidget {
  const WrappedBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<WrappedCubit, WrappedState>(
      buildWhen: (prev, curr) => prev.showBanner != curr.showBanner || prev.year != curr.year,
      builder: (context, state) => AnimatedSize(
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
        alignment: Alignment.topCenter,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 450),
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: ScaleTransition(scale: Tween(begin: 0.96, end: 1.0).animate(animation), child: child),
          ),
          child: state.showBanner
              ? Padding(
                  key: const ValueKey('banner'),
                  padding: const EdgeInsets.fromLTRB(0, AppSpacing.sm, 0, AppSpacing.xs),
                  child: _BannerCard(year: state.year, onTap: () => openMyWrapped(context)),
                )
              : const SizedBox(key: ValueKey('none'), width: double.infinity),
        ),
      ),
    );
  }
}

class _BannerCard extends StatefulWidget {
  const _BannerCard({required this.year, required this.onTap});

  final int year;
  final VoidCallback onTap;

  @override
  State<_BannerCard> createState() => _BannerCardState();
}

class _BannerCardState extends State<_BannerCard> with TickerProviderStateMixin {
  late final AnimationController _flow = AnimationController(vsync: this, duration: const Duration(seconds: 6))
    ..repeat();
  late final AnimationController _spin = AnimationController(vsync: this, duration: const Duration(seconds: 4))
    ..repeat();
  bool _hovered = false;

  @override
  void dispose() {
    _flow.dispose();
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedScale(
        scale: _hovered ? 1.012 : 1,
        duration: AppDurations.normal,
        child: Semantics(
          button: true,
          label: 'See Your Music Year',
          child: GestureDetector(
            onTap: widget.onTap,
            child: AnimatedBuilder(
              animation: _flow,
              builder: (context, child) {
                final t = _flow.value * 2 * math.pi;
                return Container(
                  height: 84,
                  decoration: BoxDecoration(
                    borderRadius: AppRadius.xlAll,
                    gradient: LinearGradient(
                      begin: Alignment(-1 + 0.6 * math.sin(t), -1),
                      end: Alignment(1, 1 - 0.6 * math.cos(t)),
                      colors: const [Color(0xFFE2553A), Color(0xFFFF4D8D), Color(0xFF8E3BEF)],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFFF4D8D).withValues(alpha: _hovered ? 0.5 : 0.32),
                        blurRadius: _hovered ? 26 : 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: child,
                );
              },
              child: ClipRRect(
                borderRadius: AppRadius.xlAll,
                child: Stack(
                  children: [
                    // Floating confetti dots.
                    Positioned.fill(
                      child: AnimatedBuilder(
                        animation: _flow,
                        builder: (_, _) => CustomPaint(painter: _ConfettiPainter(_flow.value)),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                      child: Row(
                        children: [
                          Vinyl(
                            spin: _spin,
                            size: 56,
                            glow: const Color(0xFF2A0726),
                            artwork: const DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(colors: [Color(0xFFFFD27A), Color(0xFFFF8A65)]),
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ShimmerText(
                                  'See Your Music Year',
                                  animation: _flow,
                                  style: const TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -0.5,
                                    height: 1.1,
                                  ),
                                  colors: const [Colors.white, Color(0xFFFFE08A), Colors.white],
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  'Your ${widget.year} Wrapped is ready to play',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white.withValues(alpha: 0.88),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          AnimatedBuilder(
                            animation: _flow,
                            builder: (_, child) => Transform.translate(
                              offset: Offset(3 * math.sin(_flow.value * 2 * math.pi * 3), 0),
                              child: child,
                            ),
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white.withValues(alpha: 0.22),
                              ),
                              child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 26),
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
        ),
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.t);

  final double t;

  static final _dots = List.generate(14, (i) {
    final r = math.Random(i * 7 + 3);
    return (r.nextDouble(), r.nextDouble(), 2 + r.nextDouble() * 3.5, r.nextDouble());
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (final (x, y, radius, phase) in _dots) {
      final dy = (y + t * (0.4 + phase * 0.6)) % 1;
      final alpha = 0.18 + 0.25 * math.sin((t + phase) * 2 * math.pi).abs();
      canvas.drawCircle(
        Offset(size.width * (0.2 + x * 0.8), size.height * (1 - dy)),
        radius,
        Paint()..color = Colors.white.withValues(alpha: alpha),
      );
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t;
}

/// Settings entry for rewatching Wrapped while the campaign is live.
class WrappedSettingsTile extends StatelessWidget {
  const WrappedSettingsTile({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<WrappedCubit, WrappedState>(
      builder: (context, state) {
        if (!state.isAvailable) return const SizedBox.shrink();
        final until = state.wrapped?.availableUntil?.toLocal();

        return Column(
          children: [
            ListTile(
              leading: Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(colors: [Color(0xFFE2553A), Color(0xFFFF4D8D), Color(0xFF8E3BEF)]),
                ),
                child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 22),
              ),
              title: Text('Your ${state.year} Wrapped', style: context.textTheme.titleMedium),
              subtitle: Text(
                until == null
                    ? 'Relive your year in music'
                    : 'Relive your year in music\nAvailable until ${_formatDate(until)}',
              ),
              trailing: const Icon(Icons.play_circle_fill_rounded),
              onTap: () => openMyWrapped(context),
            ),
            const Divider(),
          ],
        );
      },
    );
  }
}

String _formatDate(DateTime d) {
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${months[d.month - 1]} ${d.day}, ${d.year}';
}
