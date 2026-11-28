import 'package:commandvibe/core/ui/window_size.dart';
import 'package:flutter/material.dart';

/// A bottom sheet on a phone, a centred dialog from a tablet up; returns what the content pops.
///
/// The choice follows the whole window: a sheet stretched across a desktop reads poorly.
Future<T?> showAdaptiveSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  WidgetBuilder? dialogBuilder,
  bool showDragHandle = true,
}) {
  final size = WindowSize.forWidth(MediaQuery.sizeOf(context).width);
  if (size == WindowSize.compact) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      showDragHandle: showDragHandle,
      builder: builder,
    );
  }
  return showDialog<T>(
    context: context,
    builder: (context) => Dialog(
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 560,
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: Padding(
          padding: const EdgeInsets.only(top: 16),
          child: (dialogBuilder ?? builder)(context),
        ),
      ),
    ),
  );
}
