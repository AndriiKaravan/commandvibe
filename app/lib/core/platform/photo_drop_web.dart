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

  /// Without a `dragover` for this long, a drag whose `dragleave` never came is over; browsers send one every 350 ms ± 200.
  static const _silence = Duration(milliseconds: 1200);

  Timer? _silenceTimer;
  int _depth = 0;
  bool _hovering = false;

  void _hover(bool active) {
    _silenceTimer?.cancel();
    _silenceTimer = null;
    if (active) {
      _silenceTimer = Timer(_silence, () => _end());
    }
    if (_hovering != active) {
      _hovering = active;
      _controller.add(PhotoDropHover(active: active));
    }
  }

  void _end() {
    _depth = 0;
    _hover(false);
  }

  void _attach() {
    // Without preventDefault on dragover the browser would open a dropped file instead of handing it over.
    // Safari reports no relatedTarget and child elements send their own enter/leave pairs, so the
    // highlight follows a counter, a silence timeout and the end of the drag, not one `dragleave`.
    _on('dragenter', (event) {
      if (_hasFiles(event)) {
        event.preventDefault();
        _depth++;
        _hover(true);
      }
    });
    _on('dragover', (event) {
      if (_hasFiles(event)) {
        event.preventDefault();
        _hover(true);
      }
    });
    _on('dragleave', (event) {
      if (_hasFiles(event)) {
        _depth = _depth > 0 ? _depth - 1 : 0;
        if (_depth == 0) {
          _hover(false);
        }
      }
    });
    _on('dragend', (_) => _end());
    web.window.addEventListener('blur', _onBlur);
    _on('drop', (event) {
      if (!_hasFiles(event)) {
        return;
      }
      event.preventDefault();
      _end();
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

  late final JSFunction _onBlur = ((web.Event _) => _end()).toJS;

  void _detach() {
    _silenceTimer?.cancel();
    _silenceTimer = null;
    _depth = 0;
    _hovering = false;
    web.window.removeEventListener('blur', _onBlur);
    for (final (type, listener) in _listeners) {
      web.window.removeEventListener(type, listener);
    }
    _listeners.clear();
  }
}
