import 'dart:typed_data';

enum ReceiptImageSource { camera, gallery }

class PickedReceiptImage {
  const PickedReceiptImage({
    required this.bytes,
    required this.mimeType,
    required this.fileName,
  });

  final Uint8List bytes;
  final String mimeType;
  final String fileName;
}
