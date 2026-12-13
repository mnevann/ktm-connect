import 'package:flutter/services.dart';
import 'package:printing/printing.dart';

import '../utils/lyrics.dart';
import 'app_state.dart';
import 'cell_pdf.dart';

/// Membuat PDF lagu sel dari state aplikasi.
Future<Uint8List> cellPdfBytes(AppState state) async {
  final fonts = CellPdfFonts(
    regular: await rootBundle.load('assets/fonts/Arimo-Regular.ttf'),
    bold: await rootBundle.load('assets/fonts/Arimo-Bold.ttf'),
  );
  return buildCellPdf(
    title: state.cell.title,
    songs: [
      for (final (song, version) in state.cellSongs)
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

/// Di web: langsung terunduh. Di Android: muncul menu bagikan/simpan.
Future<void> downloadCellPdf(AppState state) async {
  final bytes = await cellPdfBytes(state);
  await Printing.sharePdf(
    bytes: bytes,
    filename: cellPdfFileName(state.cell.title),
  );
}
