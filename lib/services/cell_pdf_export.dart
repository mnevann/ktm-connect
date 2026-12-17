import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:printing/printing.dart';

import '../models/cell_controller.dart';
import '../theme/app_colors.dart';
import '../utils/lyrics.dart';
import 'cell_pdf.dart';
import 'pdf_share.dart';
import 'pdf_share_stub.dart' if (dart.library.js_interop) 'pdf_share_web.dart';

/// Membuat PDF lagu sel dari state aplikasi.
Future<Uint8List> cellPdfBytes(CellListController state) async {
  final fonts = CellPdfFonts(
    regular: await rootBundle.load('assets/fonts/Arimo-Regular.ttf'),
    bold: await rootBundle.load('assets/fonts/Arimo-Bold.ttf'),
  );
  return buildCellPdf(
    title: state.title,
    songs: [
      for (final (song, version) in state.songs)
        if (state.editedLyric(song, version) case final doc?)
          CellPdfSong.styled(doc.title, doc.lyricLines)
        else
          CellPdfSong(song.displayTitle, lyricLines(version.chordPro)),
    ],
    fonts: fonts,
  );
}

/// Nama file dari judul, mis. "LAGU SEL (08-10-26)" -> "LAGU SEL 08-10-26.pdf",
/// sama seperti nama file contoh.
String cellPdfFileName(String title) {
  final clean = title
      .replaceAll(RegExp(r'[()]'), '')
      .replaceAll(RegExp(r'[\\/:*?"<>|]'), '-')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  return '${clean.isEmpty ? 'Lagu Sel' : clean}.pdf';
}

bool get _isMobileWeb =>
    kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.android);

/// - Android (aplikasi): menu bagikan/simpan bawaan Android.
/// - Web di HP (iPhone/Android): share sheet bawaan HP, jadi bisa
///   "Simpan ke Files", kirim ke WhatsApp, dll.
/// - Web di laptop: file langsung terunduh.
Future<void> downloadCellPdf(
  BuildContext context,
  CellListController state,
) async {
  final bytes = await cellPdfBytes(state);
  final name = cellPdfFileName(state.title);

  if (_isMobileWeb) {
    var result = await sharePdfOnWeb(bytes, name);
    // Safari minta ketukan baru karena PDF dibuat dulu: tampilkan tombol.
    if (result == WebShareResult.needsTap && context.mounted) {
      result = await _askToShare(context, bytes, name);
    }
    if (result != WebShareResult.unsupported) return;
  }
  await Printing.sharePdf(bytes: bytes, filename: name);
}

Future<WebShareResult> _askToShare(
  BuildContext context,
  Uint8List bytes,
  String name,
) async {
  final result = await showModalBottomSheet<WebShareResult>(
    context: context,
    backgroundColor: AppColors.white,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'PDF siap',
              style: TextStyle(
                fontFamily: AppFonts.serif,
                fontWeight: FontWeight.w600,
                fontSize: 22,
                color: AppColors.brown,
              ),
            ),
            const SizedBox(height: 4),
            Text(name, style: const TextStyle(color: AppColors.textMuted)),
            const SizedBox(height: 18),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.brown,
                foregroundColor: AppColors.white,
                minimumSize: const Size.fromHeight(50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              // Dipanggil langsung di ketukan ini supaya Safari mengizinkan.
              onPressed: () async {
                final r = await sharePdfOnWeb(bytes, name);
                if (context.mounted) Navigator.pop(context, r);
              },
              icon: const Icon(Icons.ios_share_rounded),
              label: const Text('Simpan / Bagikan PDF'),
            ),
            const SizedBox(height: 8),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: AppColors.brown),
              onPressed: () =>
                  Navigator.pop(context, WebShareResult.unsupported),
              child: const Text('Buka PDF saja'),
            ),
          ],
        ),
      ),
    ),
  );
  return result ?? WebShareResult.cancelled;
}
