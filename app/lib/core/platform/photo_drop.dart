import 'package:commandvibe/core/platform/photo_source.dart';
import 'package:commandvibe/core/platform/photo_drop_stub.dart'
    if (dart.library.js_interop) 'package:commandvibe/core/platform/photo_drop_web.dart'
    as platform;

sealed class PhotoDropEvent {
  const PhotoDropEvent();
}

/// A file is being dragged over the page, or has left it.
class PhotoDropHover extends PhotoDropEvent {
  const PhotoDropHover({required this.active});

  final bool active;
}

/// Files were dropped; only the first is read, [count] says how many came.
class PhotoDropped extends PhotoDropEvent {
  const PhotoDropped(this.photo, {required this.count});

  final PickedPhoto photo;
  final int count;
}

/// Files dragged onto the page; empty on platforms without drag and drop.
abstract interface class PhotoDrops {
  factory PhotoDrops.platform() => platform.createPhotoDrops();

  /// Listening starts and stops with the stream's listeners.
  Stream<PhotoDropEvent> get events;
}
