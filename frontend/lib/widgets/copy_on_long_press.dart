import 'package:basement_music/logger.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Copies [text] to the clipboard when [child] is long-pressed.
///
/// Only long-press is claimed, so taps, drags and mouse text selection keep
/// going to the surrounding widgets (play, open, reorder, `SelectionArea`).
/// Being the deeper detector, it also wins the long-press over an enclosing
/// `SelectionArea`, which would otherwise select a single word.
class CopyOnLongPress extends StatelessWidget {
  final String text;

  /// What is being copied, for the confirmation, e.g. "Track name".
  final String label;
  final Widget child;

  const CopyOnLongPress({super.key, required this.text, required this.label, required this.child});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPress: text.isEmpty
          ? null
          : () {
              Feedback.forLongPress(context);
              copyText(context, text, label: label);
            },
      child: child,
    );
  }
}

/// Copies [text] and confirms it with a snackbar ("[label] copied").
Future<void> copyText(BuildContext context, String text, {required String label}) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  try {
    await Clipboard.setData(ClipboardData(text: text));
    messenger?.showSnackBar(SnackBar(content: Text('$label copied')));
  } catch (e) {
    logger.e('Error copying $label: $e');
    messenger?.showSnackBar(const SnackBar(content: Text('Could not copy')));
  }
}
