import 'dart:math' as math;

import 'package:basement_music/audio_player_handler.dart';
import 'package:basement_music/models/wrapped.dart';
import 'package:basement_music/widgets/wrapped/wrapped_audio.dart';
import 'package:basement_music/widgets/wrapped/wrapped_stories.dart';
import 'package:basement_music/widgets/wrapped/wrapped_theme.dart';
import 'package:basement_music/widgets/wrapped/wrapped_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Instagram-style story player for a Wrapped report: segmented progress,
/// tap left/right to move, hold to pause, arrow keys / space / escape on
/// desktop. Each story plays its own soundtrack snippet.
class WrappedPlayer extends StatefulWidget {
  const WrappedPlayer({super.key, required this.report, required this.onClose});

  final WrappedReport report;
  final VoidCallback onClose;

  @override
  State<WrappedPlayer> createState() => WrappedPlayerState();
}

class WrappedPlayerState extends State<WrappedPlayer> with TickerProviderStateMixin {
  late final List<WrappedStory> _stories = buildWrappedStories(widget.report);
  late final WrappedAudio _audio;

  late final AnimationController _progress = AnimationController(vsync: this)..addStatusListener(_onProgressStatus);
  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3600),
  );
  late final AnimationController _loop = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600))
    ..repeat();
  late final AnimationController _spin = AnimationController(vsync: this, duration: const Duration(seconds: 6))
    ..repeat();
  int _index = 0;
  bool _paused = false;

  int get index => _index;
  int get count => _stories.length;

  @override
  void initState() {
    super.initState();
    _audio = WrappedAudio(baseUrl: context.read<AudioPlayerHandler>().appConfig.baseUrl);
    // A global handler rather than a Focus node: on web, focus can move to
    // semantics or browser chrome and keys would silently stop working.
    HardwareKeyboard.instance.addHandler(_onKey);
    _show(0);
  }

  @override
  void dispose() {
    _progress.dispose();
    _entrance.dispose();
    _loop.dispose();
    _spin.dispose();
    HardwareKeyboard.instance.removeHandler(_onKey);
    _audio.dispose();
    super.dispose();
  }

  void _show(int index) {
    final story = _stories[index];
    setState(() => _index = index);
    _entrance.forward(from: 0);
    _progress
      ..duration = story.duration
      ..forward(from: 0);
    _audio.play(story.soundtrack);
    if (_paused) _setPaused(false);
  }

  void _onProgressStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && _index < _stories.length - 1) next();
  }

  void next() {
    if (_index < _stories.length - 1) _show(_index + 1);
  }

  void previous() => _show(math.max(0, _index - 1));

  void replay() => _show(0);

  void _setPaused(bool paused) {
    setState(() => _paused = paused);
    if (paused) {
      _progress.stop();
      _spin.stop();
      _audio.pause();
    } else {
      if (_progress.value < 1) _progress.forward();
      _spin.repeat();
      _audio.resume();
    }
  }

  bool _onKey(KeyEvent event) {
    if (event is! KeyDownEvent || !mounted) return false;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowRight) {
      next();
    } else if (key == LogicalKeyboardKey.arrowLeft) {
      previous();
    } else if (key == LogicalKeyboardKey.space) {
      _setPaused(!_paused);
    } else if (key == LogicalKeyboardKey.escape) {
      widget.onClose();
    } else {
      return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final story = _stories[_index];

    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = math.min(constraints.maxWidth / 390, constraints.maxHeight / 780).clamp(0.78, 1.15);
        final storyContext = WrappedStoryContext(
          report: widget.report,
          palette: story.palette,
          entrance: _entrance,
          loop: _loop,
          spin: _spin,
          scale: scale,
          onReplay: replay,
          onClose: widget.onClose,
        );

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (details) => details.localPosition.dx < constraints.maxWidth * 0.3 ? previous() : next(),
          onLongPressStart: (_) => _setPaused(true),
          onLongPressEnd: (_) => _setPaused(false),
          child: WrappedBackground(
            palette: story.palette,
            child: Stack(
              children: [
                Positioned.fill(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 520),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: ScaleTransition(scale: Tween(begin: 1.06, end: 1.0).animate(animation), child: child),
                    ),
                    child: KeyedSubtree(
                      key: ValueKey(story.id),
                      child: SafeArea(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(22, 52 * scale, 22, 78 * scale),
                          child: story.builder(storyContext),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(right: 0, top: 0, child: SafeArea(child: _controls())),
                Positioned(left: 16, right: 16, bottom: 14, child: SafeArea(top: false, child: _nowPlaying(story))),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Just the two controls a viewer needs: sound and close.
  Widget _controls() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 6, 6, 0),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_paused) const Icon(Icons.pause_rounded, color: Colors.white70, size: 20),
          ValueListenableBuilder<bool>(
            valueListenable: _audio.muted,
            builder: (_, muted, _) => IconButton(
              tooltip: muted ? 'Unmute' : 'Mute',
              color: Colors.white,
              onPressed: _audio.toggleMute,
              icon: Icon(muted ? Icons.volume_off_rounded : Icons.volume_up_rounded),
            ),
          ),
          IconButton(
            tooltip: 'Close',
            color: Colors.white,
            onPressed: widget.onClose,
            icon: const Icon(Icons.close_rounded),
          ),
        ],
      ),
    );
  }

  Widget _nowPlaying(WrappedStory story) {
    return ValueListenableBuilder<WrappedTrack?>(
      valueListenable: _audio.nowPlaying,
      builder: (_, track, _) => AnimatedSwitcher(
        duration: const Duration(milliseconds: 400),
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween(begin: const Offset(0, 0.4), end: Offset.zero).animate(animation),
            child: child,
          ),
        ),
        child: track == null
            ? const SizedBox(height: 52)
            : Align(
                key: ValueKey('${story.id}-${track.id}'),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(6, 6, 16, 6),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.32),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        RotationTransition(
                          turns: _spin,
                          child: WrappedArtwork(
                            path: widget.report.artworkFor(track),
                            version: track.updatedAt,
                            size: 40,
                            circle: true,
                            colors: [story.palette.blobA, story.palette.blobB],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Flexible(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                story.soundtrackCaption.toUpperCase(),
                                style: WrappedText.eyebrow(color: story.palette.accent).copyWith(fontSize: 9.5),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                '${track.title} · ${track.artist}',
                                style: WrappedText.body(13, weight: FontWeight.w700),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        ValueListenableBuilder<bool>(
                          valueListenable: _audio.muted,
                          builder: (_, muted, _) =>
                              EqualizerBars(animation: _loop, color: story.palette.accent, playing: !muted && !_paused),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}
