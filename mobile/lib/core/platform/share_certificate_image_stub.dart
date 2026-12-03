import 'dart:typed_data';

import 'package:share_plus/share_plus.dart';

Future<void> shareCertificateImage({
  required Uint8List bytes,
  required String text,
  required String fileName,
}) async {
  await Share.shareXFiles([
    XFile.fromData(bytes, mimeType: 'image/png', name: fileName),
  ], text: text);
}
