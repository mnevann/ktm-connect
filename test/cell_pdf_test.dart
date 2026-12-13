import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:ktm_connect/models/song.dart';
import 'package:ktm_connect/services/cell_pdf.dart';
import 'package:ktm_connect/utils/lyrics.dart';

ByteData _font(String name) =>
    ByteData.sublistView(File('assets/fonts/$name').readAsBytesSync());

void main() {
  test('lyricLines strips chords and formats Reff', () {
    final lines = lyricLines(
      '[G]Ada satu so[Am]batku , ber - [D]sama\n[C]  [D]\n\nReff : [G]Haleluya [D]Amin \uf0e0 reff',
    );
    expect(lines, ['Ada satu sobatku, bersama', '', 'Reff:', 'Haleluya Amin']);
  });

  test('lyricLines joins chord syllables but keeps kata ulang', () {
    expect(
      lyricLines(
        "dengan sege-[D]nap hati\nLebih dari s’ga-lanya, sama-sama\nkepada-Mu selama-lamanya mu - li-a",
      ),
      [
        'dengan segenap hati',
        'Lebih dari s’galanya, sama-sama',
        'kepada-Mu selama-lamanya mulia',
      ],
    );
  });

  test('builds a cell PDF like the sample', () async {
    final json = jsonDecode(
      File('assets/data/katalog-lagu-camping.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final songs = (json['songs'] as List)
        .map((e) => Song.fromJson(e as Map<String, dynamic>))
        .toList();
    const wanted = [
      'roh kudus kau hadir',
      'bersyukurlah',
      'bersuka dalam tuhan',
      'anggur baru',
      'sejauh timur',
      'kasih pasti lemah lembut',
      'kau yang terindah',
    ];
    final picked = <CellPdfSong>[];
    for (final w in wanted) {
      final s = songs.where((s) => s.searchTitle.startsWith(w)).firstOrNull;
      if (s == null) continue;
      final v = s.versions.first;
      picked.add(CellPdfSong(s.displayTitle, lyricLines(v.chordPro)));
    }
    expect(picked, isNotEmpty);

    final bytes = await buildCellPdf(
      title: 'LAGU TL (08-10-26)',
      songs: picked,
      fonts: CellPdfFonts(
        regular: _font('Arimo-Regular.ttf'),
        bold: _font('Arimo-Bold.ttf'),
      ),
    );
    expect(bytes.length, greaterThan(1000));
    final out = Platform.environment['CELL_PDF_OUT'];
    if (out != null) File(out).writeAsBytesSync(bytes);
  });
}
