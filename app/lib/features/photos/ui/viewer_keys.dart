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

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
    bindings: {
      const SingleActivator(LogicalKeyboardKey.arrowLeft): onPrevious,
      const SingleActivator(LogicalKeyboardKey.arrowRight): onNext,
      const SingleActivator(LogicalKeyboardKey.escape): onClose,
    },
    child: Focus(autofocus: true, child: child),
  );
}
