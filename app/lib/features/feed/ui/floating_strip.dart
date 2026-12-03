import 'dart:ui';

import 'package:commandvibe/core/theme/glass_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// How far a strip under the title bar has slid away: it follows the feed down and comes back as
/// soon as the feed moves up, like the bar of a photo app.
class StripShift extends ValueNotifier<double> {
  StripShift() : super(0);

  double _height = 0;

  /// The strip's height; it never slides further than that.
  double get height => _height;
  set height(double value) {
    _height = value;
    if (this.value > value) {
      this.value = value;
    }
  }

  /// Follows a vertical scroll of the feed under it.
  bool follow(ScrollUpdateNotification notification) {
    final delta = notification.scrollDelta;
    final metrics = notification.metrics;
    // Only the feed itself moves the strip; not a list inside it, nor the bounce past its end.
    if (notification.depth != 0 ||
        metrics.axis != Axis.vertical ||
        delta == null ||
        metrics.pixels > metrics.maxScrollExtent) {
      return false;
    }
    value = notification.metrics.pixels <= 0
        ? 0
        : (value + delta).clamp(0, height);
    return false;
  }
}

/// A strip pinned under the title bar that slides up out of sight by [shift]; content passes behind
/// it blurred, as behind the bar.
class FloatingStrip extends StatelessWidget {
  const FloatingStrip({
    super.key,
    required this.shift,
    required this.onHeight,
    required this.child,
  });

  final StripShift shift;
  final ValueChanged<double> onHeight;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final glass = theme.extension<GlassTokens>() ?? GlassTokens.dark;
    final strip = _SizeReporter(
      onHeight: onHeight,
      child: ClipRect(
        child: BackdropFilter(
          enabled: glass.blurEnabled,
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: ColoredBox(
            color: theme.colorScheme.surface.withValues(
              alpha: glass.blurEnabled ? 0.7 : 1,
            ),
            child: child,
          ),
        ),
      ),
    );
    return ClipRect(
      child: ValueListenableBuilder<double>(
        valueListenable: shift,
        builder: (context, value, child) => FractionalTranslation(
          translation: Offset(0, shift.height == 0 ? 0 : -value / shift.height),
          child: child,
        ),
        child: strip,
      ),
    );
  }
}

class _SizeReporter extends SingleChildRenderObjectWidget {
  const _SizeReporter({required this.onHeight, super.child});

  final ValueChanged<double> onHeight;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderSizeReporter(onHeight);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderSizeReporter renderObject,
  ) => renderObject.onHeight = onHeight;
}

class _RenderSizeReporter extends RenderProxyBox {
  _RenderSizeReporter(this.onHeight);

  ValueChanged<double> onHeight;
  double? _reported;

  @override
  void performLayout() {
    super.performLayout();
    final height = size.height;
    if (height != _reported) {
      _reported = height;
      // Reported after the frame: the page lays its list out by this height.
      WidgetsBinding.instance.addPostFrameCallback((_) => onHeight(height));
    }
  }
}
