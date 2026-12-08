import 'dart:math' as math;
import 'dart:ui';

import 'package:basement_music/bloc/player_cubit/player_cubit.dart';
import 'package:basement_music/models/wrapped.dart';
import 'package:basement_music/routing/breakpoints.dart';
import 'package:basement_music/widgets/wrapped/wrapped_player.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Opens the Wrapped stories over the whole app, behind a dark blurred
/// barrier. The app's own playback is paused so the story soundtracks can
/// play.
Future<void> showWrapped(BuildContext context, WrappedReport report) async {
  final player = context.read<PlayerCubit>();
  if (player.state.isPlay) await player.pause();
  if (!context.mounted) return;

  await showGeneralDialog<void>(
    context: context,
    useRootNavigator: true,
    barrierDismissible: true,
    barrierLabel: 'Close Wrapped',
    barrierColor: Colors.black.withValues(alpha: 0.78),
    transitionDuration: const Duration(milliseconds: 520),
    pageBuilder: (context, _, _) => _WrappedOverlay(report: report),
    transitionBuilder: (context, animation, _, child) {
      final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween(begin: const Offset(0, 0.06), end: Offset.zero).animate(curved),
          child: ScaleTransition(scale: Tween(begin: 0.94, end: 1.0).animate(curved), child: child),
        ),
      );
    },
  );
}

class _WrappedOverlay extends StatelessWidget {
  const _WrappedOverlay({required this.report});

  final WrappedReport report;

  @override
  Widget build(BuildContext context) {
    void close() => Navigator.of(context).maybePop();
    final player = Material(
      type: MaterialType.transparency,
      child: WrappedPlayer(report: report, onClose: close),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        // Phones: the screens take the whole display.
        if (constraints.maxWidth < kSmallBreakpoint) return player;

        // Larger screens: a mobile-proportioned screen centred over the
        // dimmed, blurred app. Tapping outside it closes Wrapped.
        final height = math.min(constraints.maxHeight - 48, 860.0);
        final width = math.min(height * 9 / 19.5, constraints.maxWidth - 48);

        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                onTap: close,
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                  child: const ColoredBox(color: Colors.transparent),
                ),
              ),
            ),
            Center(
              child: Container(
                width: width,
                height: height,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: const [BoxShadow(color: Color(0x99000000), blurRadius: 48, offset: Offset(0, 20))],
                ),
                child: MediaQuery.removePadding(
                  context: context,
                  removeTop: true,
                  removeBottom: true,
                  removeLeft: true,
                  removeRight: true,
                  child: player,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
