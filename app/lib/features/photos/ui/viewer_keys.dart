import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// The keyboard of the photo viewer: left and right arrows between photos, Escape to close.
///
/// A phone has no such keys, so nothing changes there; on the web and on a desktop it makes the viewer
/// usable without a mouse.
class ViewerKeys extends StatelessWidget {
  const ViewerKeys({
    super.key,
    required this.onPrevious,
    required this.onNext,
    required this.onClose,
    required this.child,
  });

  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onClose;
  final Widget child;

  /// Whether a text field has the focus: the arrows move its caret and Escape belongs to it.
  static bool _typing() =>
      FocusManager.instance.primaryFocus?.context
          ?.findAncestorWidgetOfExactType<EditableText>() !=
      null;

  VoidCallback _unlessTyping(VoidCallback action) =>
      () => _typing() ? null : action();

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
    bindings: {
      const SingleActivator(LogicalKeyboardKey.arrowLeft): _unlessTyping(
        onPrevious,
      ),
      const SingleActivator(LogicalKeyboardKey.arrowRight): _unlessTyping(
        onNext,
      ),
      const SingleActivator(LogicalKeyboardKey.escape): _unlessTyping(onClose),
    },
    child: Focus(autofocus: true, child: child),
  );
}
