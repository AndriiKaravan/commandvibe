import 'dart:async';
import 'dart:js_interop';

import 'package:commandvibe/core/platform/photo_drop.dart';
import 'package:commandvibe/core/platform/photo_source.dart';
import 'package:web/web.dart' as web;

PhotoDrops createPhotoDrops({required int maxBytes}) =>
    _WebPhotoDrops(maxBytes);

class _WebPhotoDrops implements PhotoDrops {
  _WebPhotoDrops(this._maxBytes);

  final int _maxBytes;
  late final StreamController<PhotoDropEvent> _controller =
      StreamController<PhotoDropEvent>.broadcast(
        onListen: _attach,
        onCancel: _detach,
      );
  final List<(String, JSFunction)> _listeners = [];

  @override
  Stream<PhotoDropEvent> get events => _controller.stream;

  static bool _hasFiles(web.DragEvent event) {
    final types = event.dataTransfer?.types.toDart ?? const [];
    return types.any((type) => type.toDart == 'Files');
  }

  void _on(String type, void Function(web.DragEvent event) handler) {
    final listener = ((web.DragEvent event) => handler(event)).toJS;
    web.window.addEventListener(type, listener);
    _listeners.add((type, listener));
  }

  void _attach() {
    // Without preventDefault on dragover the browser would open a dropped file instead of handing it over.
    _on('dragenter', (event) {
      if (_hasFiles(event)) {
        event.preventDefault();
        _controller.add(const PhotoDropHover(active: true));
      }
    });
    _on('dragover', (event) {
      if (_hasFiles(event)) {
        event.preventDefault();
      }
    });
    _on('dragleave', (event) {
      // A null related target means the drag left the window, not just a child element.
      if (event.relatedTarget == null) {
        _controller.add(const PhotoDropHover(active: false));
      }
    });
    _on('drop', (event) {
      if (!_hasFiles(event)) {
        return;
      }
      event.preventDefault();
      _controller.add(const PhotoDropHover(active: false));
      _read(event.dataTransfer!.files);
    });
  }

  Future<void> _read(web.FileList files) async {
    if (files.length == 0) {
      return;
    }
    final file = files.item(0)!;
    if (files.length == 1 && file.size > _maxBytes) {
      _controller.add(const PhotoDropRefused(PhotoDropFailure.tooLarge));
      return;
    }
    try {
      final buffer = await file.arrayBuffer().toDart;
      _controller.add(
        PhotoDropped(
          PickedPhoto(
            bytes: buffer.toDart.asUint8List(),
            name: file.name,
            origin: PhotoOrigin.gallery,
          ),
          count: files.length,
        ),
      );
    } on Object {
      // A folder or an unreadable file rejects the read; the person gets the generic message.
      _controller.add(const PhotoDropRefused(PhotoDropFailure.unreadable));
    }
  }

  void _detach() {
    for (final (type, listener) in _listeners) {
      web.window.removeEventListener(type, listener);
    }
    _listeners.clear();
  }
}
