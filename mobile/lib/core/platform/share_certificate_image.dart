import 'dart:typed_data';

import 'share_certificate_image_stub.dart'
    if (dart.library.io) 'share_certificate_image_io.dart'
    as implementation;

Future<void> shareCertificateImage({
  required Uint8List bytes,
  required String text,
  required String fileName,
}) => implementation.shareCertificateImage(
  bytes: bytes,
  text: text,
  fileName: fileName,
);
