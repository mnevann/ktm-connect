import 'package:flutter_test/flutter_test.dart';
import 'package:ktm_connect/models/song.dart';
import 'package:ktm_connect/utils/chord_utils.dart';

void main() {
  group('chord_utils', () {
    test('mengenali baris chord', () {
      expect(isChordLine(' G Am'), isTrue);
      expect(isChordLine('E F#m G#m A B E'), isTrue);
      expect(isChordLine(' G Am C/G D7 Bes'), isTrue);
      expect(isChordLine('Ada satu sobatku yang setia'), isFalse);
      expect(isChordLine('Reff : Nama-Nya Yesus, nama-Nya Yesus'), isFalse);
    });

    test('transpose chord', () {
      expect(transposeChord('G', 2), 'A');
      expect(transposeChord('Am', 3), 'Cm');
      expect(transposeChord('F#m', 1), 'Gm');
      expect(transposeChord('C/G', 2), 'D/A');
      expect(transposeChord('B7', 1), 'C7');
      expect(transposeChord('Bb', 2, preferFlat: true), 'C');
      expect(transposeChord('E', -1, preferFlat: true), 'Eb');
    });

    test('transpose nada dasar', () {
      expect(transposeKey('1=G', 2), '1=A');
      expect(transposeKey('1=E/F', 1), '1=F/F#');
      expect(transposeKey('1=Bb', 2, preferFlat: true), '1=C');
    });

    test('lyricsOnly membuang baris chord', () {
      expect(lyricsOnly(' G Am\nAda satu sobatku').trim(), 'Ada satu sobatku');
    });
  });

  test('normalisasi pencarian', () {
    expect(normalizeForSearch('Dia s’lalu menemani'), 'dia slalu menemani');
  });

  test('parse ChordPro', () {
    final l = parseChordProLine('Reff : Nama [D]Yesus hati[G]ku [D]', 2);
    expect(l.label, 'Reff');
    expect(l.hasChords, isTrue);
    expect(l.words.length, 4);
    expect(l.words[1].first.chord, 'E');
    expect(l.words[1].first.text, 'Yesus');
    expect(l.words[2].map((p) => p.text).join(), 'hatiku');
    expect(l.words[2][1].chord, 'A');
    expect(l.words[3].single.chord, 'E');
  });

  test('judul jadi title case', () {
    expect(titleCase('ADA SATU SOBATKU'), 'Ada Satu Sobatku');
    expect(categoryFor('LAGU-LAGU ROH KUDUS'), 'Roh Kudus');
  });
}
