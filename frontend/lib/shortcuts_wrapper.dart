import 'package:basement_music/bloc/player_cubit/player_cubit.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// App-wide keyboard shortcuts (web only): Space toggles play/pause.
///
/// Uses the focus tree rather than a global HardwareKeyboard handler, so the
/// event only reaches here after it bubbled past everything focused below —
/// screens with their own Space binding (lyrics timing editor, Wrapped player)
/// keep precedence.
class ShortcutsWrapper extends StatelessWidget {
  final Widget child;

  const ShortcutsWrapper({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb) return child;

    return Focus(
      // Keeps a focus target under this widget when nothing else has focus,
      // so key events still bubble up to [_onKeyEvent].
      autofocus: true,
      skipTraversal: true,
      onKeyEvent: (_, event) => _onKeyEvent(context, event),
      child: child,
    );
  }

  KeyEventResult _onKeyEvent(BuildContext context, KeyEvent event) {
    if (event.logicalKey != LogicalKeyboardKey.space || _isTextFieldFocused()) {
      return KeyEventResult.ignored;
    }
    if (HardwareKeyboard.instance.isControlPressed ||
        HardwareKeyboard.instance.isMetaPressed ||
        HardwareKeyboard.instance.isAltPressed) {
      return KeyEventResult.ignored;
    }

    final playerCubit = context.read<PlayerCubit>();
    if (playerCubit.state.isInitial) return KeyEventResult.ignored;

    // Swallow key repeats from holding Space so it doesn't flicker.
    if (event is KeyDownEvent) {
      if (playerCubit.state.isPlay) {
        playerCubit.pause();
      } else {
        playerCubit.resume();
      }
    }
    // Handled, so a focused button isn't also activated by the same Space.
    return KeyEventResult.handled;
  }

  // EditableText wraps its focus node in a Focus widget, so the focused
  // context sits inside it whenever a text field has focus.
  bool _isTextFieldFocused() {
    final focusedContext = FocusManager.instance.primaryFocus?.context;
    if (focusedContext == null) return false;
    return focusedContext.widget is EditableText ||
        focusedContext.findAncestorWidgetOfExactType<EditableText>() != null;
  }
}
