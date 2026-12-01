import 'package:commandvibe/core/platform/photo_drop.dart';

PhotoDrops createPhotoDrops({required int maxBytes}) => _NoDrops();

class _NoDrops implements PhotoDrops {
  @override
  Stream<PhotoDropEvent> get events => const Stream.empty();
}
