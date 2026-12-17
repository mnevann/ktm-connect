import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ktm_connect/models/styled_text.dart';
import 'package:ktm_connect/services/cell_pdf.dart';
import 'package:ktm_connect/widgets/styled_text_field.dart';

ByteData _font(String name) =>
    ByteData.sublistView(File('assets/fonts/$name').readAsBytesSync());

void _type(StyledTextController c, String s) {
  for (final ch in s.split('')) {
    final at = c.selection.start;
    c.value = TextEditingValue(
      text: c.text.replaceRange(at, c.selection.end, ch),
      selection: TextSelection.collapsed(offset: at + 1),
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('gaya menempel saat mengetik, dan baris baru kembali biasa', () {
    final c = StyledTextController(StyledText.plain(''));
    c.selection = const TextSelection.collapsed(offset: 0);
    c.toggle(LyricStyle.bold);
    _type(c, 'Reff:\nHaleluya');
    expect(c.content.runs.map((r) => (r.text, r.bold)), [
      ('Reff:\n', true),
      ('Haleluya', false),
    ]);

    c.selection = const TextSelection(baseOffset: 6, extentOffset: 10);
    c.toggle(LyricStyle.underline);
    c.setColor(LyricColor.gold);
    expect(c.content.runs.map((r) => (r.text, r.underline, r.color)), [
      ('Reff:\n', false, LyricColor.normal),
      ('Hale', true, LyricColor.gold),
      ('luya', false, LyricColor.normal),
    ]);

    // Menyisipkan huruf kembar tepat di batas gaya.
    c.selection = const TextSelection.collapsed(offset: 10);
    _type(c, 'l');
    expect(c.content.runs[1].text, 'Halel');
    expect(c.content.styles.length, c.text.length);

    c.selection = const TextSelection(baseOffset: 6, extentOffset: 10);
    c.toggle(LyricStyle.underline);
    expect(c.content.runs[1].underline, isFalse);
    c.text = '';
    expect(c.content.styles, isEmpty);
  });

  test('simpan dan baca lagi', () {
    final t = StyledText('abc', [
      0,
      LyricStyle.bold,
      LyricStyle.of(color: LyricColor.red),
    ]);
    final back = StyledText.fromJson(t.toJson());
    expect(back.text, 'abc');
    expect(back.styles, t.styles);
    expect(StyledText.fromJson('rusak').text, '');
  });

  test('chord dibuang dari lirik, teks kurung siku lain tetap', () {
    final doc = LyricDoc(
      StyledText.plain('A'),
      StyledText.plain(
        '\n[G] [D/F#]\n[G]Kasih [Am] Mu Tu[D]han\n\n[2x] amin\n',
      ),
    );
    expect(doc.lyricLines.map((l) => l.text), [
      'Kasih Mu Tuhan',
      '',
      '[2x] amin',
    ]);
  });

  test('PDF dari lirik bergaya', () async {
    final body = StyledText.plain(
      'Baris biasa ’kan \u{1F64F}\n\nReff:\nSatu baris panjang sekali yang pasti harus dipecah ke baris berikutnya karena tidak muat',
    );
    for (var i = body.text.indexOf('Reff'); i < body.text.length; i++) {
      body.styles[i] = i < body.text.indexOf('Satu') + 30
          ? LyricStyle.of(bold: true, color: LyricColor.red)
          : LyricStyle.of(underline: true, color: LyricColor.gold);
    }
    final doc = LyricDoc(
      StyledText.plain('Lagu Tambahan', LyricDoc.titleStyle),
      body,
    );
    final bytes = await buildCellPdf(
      title: 'LAGU SEL (17-12-26)',
      songs: [
        CellPdfSong.styled(doc.title, doc.lyricLines),
        CellPdfSong('Lagu Buku', ['Lirik asli', '', 'Reff:', 'Amin']),
      ],
      fonts: CellPdfFonts(
        regular: _font('Arimo-Regular.ttf'),
        bold: _font('Arimo-Bold.ttf'),
      ),
    );
    expect(bytes.length, greaterThan(1000));
    final out = Platform.environment['STYLED_PDF_OUT'];
    if (out != null) File(out).writeAsBytesSync(bytes);
  });
}
