import 'dart:typed_data';

class PickedLocalImage {
  final String filename;
  final Uint8List bytes;

  const PickedLocalImage({
    required this.filename,
    required this.bytes,
  });
}
