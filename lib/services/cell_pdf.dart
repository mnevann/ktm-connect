import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Satu lagu di PDF sel: judul dan baris-baris lirik (tanpa chord).
/// Baris kosong ('') berarti jeda bait.
class CellPdfSong {
  final String title;
  final List<String> lines;
  const CellPdfSong(this.title, this.lines);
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

enum _Kind { blank, title, text }

class _Line {
  final _Kind kind;
  final String text;
  const _Line(this.kind, [this.text = '']);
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

  /// Memecah baris yang terlalu panjang per kata, seperti Word.
  List<String> wrap(String text, double size, double maxWidth) {
    if (width(text, size) <= maxWidth) return [text];
    final out = <String>[];
    var cur = '';
    for (final word in text.split(' ')) {
      final next = cur.isEmpty ? word : '$cur $word';
      if (cur.isNotEmpty && width(next, size) > maxWidth) {
        out.add(cur);
        cur = word;
      } else {
        cur = next;
      }
    }
    if (cur.isNotEmpty) out.add(cur);
    return out;
  }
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
    final lines = <_Line>[const _Line(_Kind.blank)];
    for (final t in measureBold.wrap(
      song.title,
      CellPdfLayout.textSize,
      CellPdfLayout.columnWidth,
    )) {
      lines.add(_Line(_Kind.title, t));
    }
    for (final raw in song.lines) {
      if (raw.trim().isEmpty) {
        if (lines.last.kind != _Kind.blank) lines.add(const _Line(_Kind.blank));
        continue;
      }
      for (final t in measureRegular.wrap(
        raw,
        CellPdfLayout.textSize,
        CellPdfLayout.columnWidth,
      )) {
        lines.add(_Line(_Kind.text, t));
      }
    }
    while (lines.length > 1 && lines.last.kind == _Kind.blank) {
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
    final skip = page > 0 && atColumnTop() && lines.first.kind == _Kind.blank;
    return (lines.length - (skip ? 1 : 0)) * CellPdfLayout.linePitch;
  }

  bool fits(double h) => y + h <= bottom + 0.5;

  for (final block in blocks) {
    if (!fits(heightOf(block)) && !atColumnTop()) {
      nextColumn();
    }
    for (final line in block) {
      if (line.kind == _Kind.blank && page > 0 && atColumnTop()) continue;
      if (!fits(CellPdfLayout.linePitch)) {
        nextColumn();
        if (line.kind == _Kind.blank && page > 0) continue;
      }
      pages[page].add(
        _Placed(CellPdfLayout.columnX[col], y + CellPdfLayout.textInset, line),
      );
      y += CellPdfLayout.linePitch;
    }
  }

  // 3. Gambar ke PDF.
  final textStyle = pw.TextStyle(
    font: regularFont,
    fontSize: CellPdfLayout.textSize,
    color: PdfColors.black,
  );
  final titleStyle = pw.TextStyle(
    font: boldFont,
    fontSize: CellPdfLayout.textSize,
    color: PdfColors.black,
    decoration: pw.TextDecoration.underline,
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
              if (placed.line.kind != _Kind.blank)
                pw.Positioned(
                  left: placed.x,
                  top: placed.top,
                  child: pw.Text(
                    placed.line.text,
                    style: placed.line.kind == _Kind.title
                        ? titleStyle
                        : textStyle,
                    softWrap: false,
                  ),
                ),
          ],
        ),
      ),
    );
  }
  return doc.save();
}
