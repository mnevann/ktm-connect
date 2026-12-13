import 'dart:typed_data';

import 'pdf_share.dart';

/// Di luar web tidak ada Web Share API.
Future<WebShareResult> sharePdfOnWeb(Uint8List bytes, String filename) async =>
    WebShareResult.unsupported;
