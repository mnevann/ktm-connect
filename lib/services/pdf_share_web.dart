import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import 'pdf_share.dart';

/// Membuka share sheet bawaan HP (Simpan ke Files, WhatsApp, dll)
/// lewat Web Share API.
Future<WebShareResult> sharePdfOnWeb(Uint8List bytes, String filename) async {
  final navigator = web.window.navigator;
  if (!(navigator as JSObject).has('share') ||
      !(navigator as JSObject).has('canShare')) {
    return WebShareResult.unsupported;
  }
  final file = web.File(
    [bytes.toJS].toJS,
    filename,
    web.FilePropertyBag(type: 'application/pdf'),
  );
  final data = web.ShareData(files: [file].toJS);
  if (!navigator.canShare(data)) return WebShareResult.unsupported;
  try {
    await navigator.share(data).toDart;
    return WebShareResult.shared;
  } catch (e) {
    // DOMException, mis. "AbortError: Share canceled".
    final text = e.toString();
    if (text.contains('AbortError')) return WebShareResult.cancelled;
    if (text.contains('NotAllowedError')) return WebShareResult.needsTap;
    return WebShareResult.unsupported;
  }
}
