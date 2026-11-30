import 'dart:ui' show PointerDeviceKind;

import 'package:commandvibe/features/photos/data/photos_models.dart';
import 'package:commandvibe/features/photos/ui/viewer_keys.dart';
import 'package:flutter/material.dart';

/// Swipes sideways between the photos of one day, starting on [initialMemberId]'s.
class PhotoPager extends StatefulWidget {
  const PhotoPager({
    super.key,
    required this.items,
    required this.initialMemberId,
    required this.pageBuilder,
    this.onPageChanged,
    this.onClose,
  });

  final List<SubmissionItem> items;
  final String initialMemberId;
  final Widget Function(BuildContext context, SubmissionItem item) pageBuilder;
  final void Function(SubmissionItem item)? onPageChanged;

  /// What Escape does: the viewer closes itself.
  final VoidCallback? onClose;

  @override
  State<PhotoPager> createState() => _PhotoPagerState();
}

/// Where the pager is, for a page that wants to draw arrows to its neighbours.
class PagerNavScope extends InheritedWidget {
  const PagerNavScope({
    super.key,
    required this.index,
    required this.count,
    required this.previous,
    required this.next,
    required super.child,
  });

  final int index;
  final int count;
  final VoidCallback previous;
  final VoidCallback next;

  bool get hasPrevious => index > 0;
  bool get hasNext => index < count - 1;

  static PagerNavScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PagerNavScope>();

  @override
  bool updateShouldNotify(PagerNavScope oldWidget) =>
      index != oldWidget.index || count != oldWidget.count;
}

class _PhotoPagerState extends State<PhotoPager> {
  late final PageController _controller = PageController(
    initialPage: _startIndex,
  );
  late int _index = _startIndex;

  int get _startIndex {
    final index = widget.items.indexWhere(
      (item) => item.memberId == widget.initialMemberId,
    );
    return index < 0 ? 0 : index;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  static const _slide = Duration(milliseconds: 250);

  void _previous() =>
      _controller.previousPage(duration: _slide, curve: Curves.easeOut);

  void _next() => _controller.nextPage(duration: _slide, curve: Curves.easeOut);

  @override
  Widget build(BuildContext context) => ViewerKeys(
    onPrevious: _previous,
    onNext: _next,
    onClose: widget.onClose ?? () {},
    child: PagerNavScope(
      index: _index,
      count: widget.items.length,
      previous: _previous,
      next: _next,
      // A page of the web has a mouse, and a PageView drags only by touch unless told otherwise.
      child: ScrollConfiguration(
        behavior: ScrollConfiguration.of(context).copyWith(
          dragDevices: {
            PointerDeviceKind.touch,
            PointerDeviceKind.mouse,
            PointerDeviceKind.trackpad,
            PointerDeviceKind.stylus,
          },
        ),
        child: PageView.builder(
          controller: _controller,
          itemCount: widget.items.length,
          onPageChanged: (index) {
            setState(() => _index = index);
            widget.onPageChanged?.call(widget.items[index]);
          },
          itemBuilder: (context, index) =>
              widget.pageBuilder(context, widget.items[index]),
        ),
      ),
    ),
  );
}
