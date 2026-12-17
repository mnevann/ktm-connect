import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/styled_text.dart';

/// Satu lagu di PDF sel: judul dan baris-baris lirik (tanpa chord).
/// Baris kosong ('') berarti jeda bait.
class CellPdfSong {
  final StyledText title;
  final List<StyledText> lines;

  /// Lirik asli: judul tebal bergaris bawah, lirik biasa.
  CellPdfSong(String title, List<String> lines)
    : title = StyledText.plain(title, LyricDoc.titleStyle),
      lines = [for (final l in lines) StyledText.plain(l)];

  /// Lirik yang diedit di Sel, dengan gaya pilihan sendiri.
  const CellPdfSong.styled(this.title, this.lines);
}

/// Font untuk PDF. Arimo dipakai karena ukurannya sama persis dengan Arial
/// (Arial sendiri tidak boleh dibundel ke aplikasi).
class CellPdfFonts {
  final ByteData regular;
  final ByteData bold;
  const CellPdfFonts({required this.regular, required this.bold});
}

/// Ukuran tata letak, diambil dari contoh "LAGU TL 08-10-26.pdf":
/// kertas Letter, margin 1 inci, 2 kolom lebar 216pt dengan jarak 36pt,
/// judul halaman Arial Bold 10pt bergaris bawah di tengah, judul lagu
/// Arial Bold 9pt bergaris bawah, lirik Arial 9pt, spasi 1,5 baris.
class CellPdfLayout {
  static const pageFormat = PdfPageFormat.letter; // 612 x 792 pt
  static const marginTop = 72.0;
  static const marginBottom = 72.0;
  static const columnX = [72.0, 324.0];
  static const columnWidth = 216.0;

  static const headerSize = 10.0;
  static const textSize = 9.0;

  /// Tinggi satu baris 9pt dengan spasi 1,5 (1,15 x 9 x 1,5).
  static const linePitch = 15.525;

  /// Posisi atas baris pertama kolom di halaman 1 (setelah judul halaman).
  static const firstPageColumnTop = 109.7;

  /// Posisi atas judul halaman dan titik tengahnya (sesuai contoh).
  static const headerTop = 71.3;
  static const headerCenterX = 300.8;

  /// Jarak dari atas baris ke atas huruf, supaya posisi teks sama dengan Word.
  static const textInset = 0.3;
}

class _Line {
  /// Kosong = jeda bait.
  final StyledText? text;
  const _Line(this.text);
  const _Line.blank() : text = null;
  bool get isBlank => text == null;
}

class _Placed {
  final double x, top;
  final _Line line;
  const _Placed(this.x, this.top, this.line);
}

/// Mengukur lebar teks memakai metrik font TTF.
class _Measure {
  _Measure(ByteData data) : _ttf = TtfParser(data);
  final TtfParser _ttf;

  double width(String s, double size) {
    var w = 0.0;
    for (final r in s.runes) {
      final g = _ttf.charToGlyphIndexMap[r] ?? 0;
      w += _ttf.glyphInfoMap[g]?.advanceWidth ?? 0.5;
    }
    return w * size;
  }
}

/// Memecah baris yang terlalu panjang per kata, seperti Word.
List<StyledText> _wrap(
  StyledText line,
  double size,
  double maxWidth,
  _Measure regular,
  _Measure bold,
) {
  double width(int start, int end) {
    var w = 0.0;
    for (final r in line.range(start, end).runs) {
      w += (r.bold ? bold : regular).width(r.text, size);
    }
    return w;
  }

  final text = line.text;
  if (width(0, text.length) <= maxWidth) return [line];
  final out = <StyledText>[];
  var start = 0; // awal baris sekarang
  var end = 0; // akhir kata terakhir yang muat
  var wordStart = 0;
  while (wordStart <= text.length) {
    final space = text.indexOf(' ', wordStart);
    final wordEnd = space < 0 ? text.length : space;
    if (end > start && width(start, wordEnd) > maxWidth) {
      out.add(line.range(start, end));
      start = wordStart;
    }
    end = wordEnd;
    wordStart = wordEnd + 1;
  }
  if (end > start) out.add(line.range(start, end));
  return out;
}

/// Membuat PDF daftar lagu sel dengan format yang sama dengan contoh.
Future<Uint8List> buildCellPdf({
  required String title,
  required List<CellPdfSong> songs,
  required CellPdfFonts fonts,
}) async {
  final regularFont = pw.Font.ttf(fonts.regular);
  final boldFont = pw.Font.ttf(fonts.bold);
  final measureRegular = _Measure(fonts.regular);
  final measureBold = _Measure(fonts.bold);

  // 1. Ubah tiap lagu jadi baris-baris siap cetak.
  final blocks = <List<_Line>>[];
  for (final song in songs) {
    List<StyledText> wrap(StyledText t) => _wrap(
      t,
      CellPdfLayout.textSize,
      CellPdfLayout.columnWidth,
      measureRegular,
      measureBold,
    );
    final lines = <_Line>[const _Line.blank()];
    for (final t in wrap(song.title)) {
      lines.add(_Line(t));
    }
    for (final raw in song.lines) {
      if (raw.isBlank) {
        if (!lines.last.isBlank) lines.add(const _Line.blank());
        continue;
      }
      for (final t in wrap(raw)) {
        lines.add(_Line(t));
      }
    }
    while (lines.length > 1 && lines.last.isBlank) {
      lines.removeLast();
    }
    blocks.add(lines);
  }

  // 2. Susun ke kolom dan halaman. Satu lagu diusahakan utuh dalam satu
  //    kolom; kalau tidak muat, pindah ke kolom berikutnya. Lagu yang lebih
  //    panjang dari satu kolom dipotong per baris.
  final pages = <List<_Placed>>[[]];
  var page = 0;
  var col = 0;
  const bottom = 792.0 - CellPdfLayout.marginBottom;
  double colTop(int p) =>
      p == 0 ? CellPdfLayout.firstPageColumnTop : CellPdfLayout.marginTop;
  var y = colTop(0);

  bool atColumnTop() => y == colTop(page);

  void nextColumn() {
    if (col == 0) {
      col = 1;
    } else {
      col = 0;
      page++;
      pages.add([]);
    }
    y = colTop(page);
  }

  double heightOf(List<_Line> lines) {
    // Baris kosong di awal kolom hanya dipakai di halaman pertama.
    final skip = page > 0 && atColumnTop() && lines.first.isBlank;
    return (lines.length - (skip ? 1 : 0)) * CellPdfLayout.linePitch;
  }

  bool fits(double h) => y + h <= bottom + 0.5;

  for (final block in blocks) {
    if (!fits(heightOf(block)) && !atColumnTop()) {
      nextColumn();
    }
    for (final line in block) {
      if (line.isBlank && page > 0 && atColumnTop()) continue;
      if (!fits(CellPdfLayout.linePitch)) {
        nextColumn();
        if (line.isBlank && page > 0) continue;
      }
      pages[page].add(
        _Placed(CellPdfLayout.columnX[col], y + CellPdfLayout.textInset, line),
      );
      y += CellPdfLayout.linePitch;
    }
  }

  // 3. Gambar ke PDF.
  pw.TextStyle styleOf(StyledRun r) => pw.TextStyle(
    font: r.bold ? boldFont : regularFont,
    fontSize: CellPdfLayout.textSize,
    color: r.color.argb == null
        ? PdfColors.black
        : PdfColor.fromInt(r.color.argb!),
    decoration: r.underline ? pw.TextDecoration.underline : null,
  );
  final headerStyle = pw.TextStyle(
    font: boldFont,
    fontSize: CellPdfLayout.headerSize,
    color: PdfColors.black,
    decoration: pw.TextDecoration.underline,
  );
  final headerWidth = measureBold.width(title, CellPdfLayout.headerSize);

  final doc = pw.Document(title: title, author: 'KTM Connect');
  for (var p = 0; p < pages.length; p++) {
    doc.addPage(
      pw.Page(
        pageFormat: CellPdfLayout.pageFormat,
        margin: pw.EdgeInsets.zero,
        build: (context) => pw.Stack(
          children: [
            if (p == 0)
              pw.Positioned(
                left: CellPdfLayout.headerCenterX - headerWidth / 2,
                top: CellPdfLayout.headerTop,
                child: pw.Text(title, style: headerStyle),
              ),
            for (final placed in pages[p])
              if (placed.line.text case final line?)
                pw.Positioned(
                  left: placed.x,
                  top: placed.top,
                  child: pw.RichText(
                    softWrap: false,
                    text: pw.TextSpan(
                      children: [
                        for (final r in line.runs)
                          pw.TextSpan(text: r.text, style: styleOf(r)),
                      ],
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
  return doc.save();
}
