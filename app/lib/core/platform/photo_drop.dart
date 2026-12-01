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

/// Why a dropped file was not read.
enum PhotoDropFailure { tooLarge, unreadable }

/// A dropped file that was refused before its bytes were read.
class PhotoDropRefused extends PhotoDropEvent {
  const PhotoDropRefused(this.failure);

  final PhotoDropFailure failure;
}

/// Files dragged onto the page; empty on platforms without drag and drop.
abstract interface class PhotoDrops {
  /// Files above [maxBytes] are refused without being read into memory.
  factory PhotoDrops.platform({required int maxBytes}) =>
      platform.createPhotoDrops(maxBytes: maxBytes);

  /// Listening starts and stops with the stream's listeners.
  Stream<PhotoDropEvent> get events;
}
