/// Utilitas chord: mengenali baris chord dan transpose.
library;

const _sharps = [
  'C',
  'C#',
  'D',
  'D#',
  'E',
  'F',
  'F#',
  'G',
  'G#',
  'A',
  'A#',
  'B',
];
const _flats = [
  'C',
  'Db',
  'D',
  'Eb',
  'E',
  'F',
  'Gb',
  'G',
  'Ab',
  'A',
  'Bb',
  'B',
];

/// Root chord yang dipakai di buku: C, C#, Db, ... juga notasi Belanda "Bes", "Es".
final _chordToken = RegExp(
  r'^\(?([A-G])(#|b|es|is|s)?'
  r'((?:maj|min|dim|aug|sus|add|m|M|\+|-|°|\d)*)'
  r'(?:/([A-G])(#|b|es|is)?)?\)?[.,]*$',
);

int? _noteIndex(String root, String? acc) {
  const base = {'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'B': 11};
  var i = base[root];
  if (i == null) return null;
  switch (acc) {
    case '#':
    case 'is':
      i += 1;
    case 'b':
    case 'es':
    case 's':
      i -= 1;
  }
  return (i + 12) % 12;
}

String _noteName(int index, {required bool preferFlat}) =>
    (preferFlat ? _flats : _sharps)[(index % 12 + 12) % 12];

bool isChordToken(String token) => _chordToken.hasMatch(token);

/// Baris dianggap baris chord kalau minimal 70% kata di dalamnya adalah chord.
/// Awalan seperti "Reff :" atau "Intro :" diabaikan.
bool isChordLine(String line) {
  final tokens = line
      .trim()
      .split(RegExp(r'\s+'))
      .where((t) => t.isNotEmpty && t != ':' && t != '|' && t != '-')
      .where(
        (t) => !RegExp(
          r'^(reff|intro|int|coda|ending|chorus|bridge|interlude)\s*:?$',
          caseSensitive: false,
        ).hasMatch(t),
      )
      .toList();
  if (tokens.isEmpty) return false;
  final chords = tokens.where(isChordToken).length;
  return chords / tokens.length >= 0.7;
}

String transposeChord(String token, int steps, {bool preferFlat = false}) {
  final m = _chordToken.firstMatch(token);
  if (m == null || steps % 12 == 0) return token;
  final open = token.startsWith('(') ? '(' : '';
  final close = token.endsWith(')') ? ')' : '';
  final trailing = RegExp(r'[.,]*$')
      .firstMatch(token.replaceAll(')', ''))!
      .group(0)!;

  final rootIdx = _noteIndex(m.group(1)!, m.group(2));
  if (rootIdx == null) return token;
  var out =
      _noteName(rootIdx + steps, preferFlat: preferFlat) + (m.group(3) ?? '');
  if (m.group(4) != null) {
    final bassIdx = _noteIndex(m.group(4)!, m.group(5));
    if (bassIdx != null) {
      out += '/${_noteName(bassIdx + steps, preferFlat: preferFlat)}';
    }
  }
  return '$open$out$close$trailing';
}

/// Transpose satu baris chord dengan tetap menjaga spasi semula sebisa mungkin.
String transposeChordLine(String line, int steps, {bool preferFlat = false}) {
  if (steps % 12 == 0) return line;
  return line.replaceAllMapped(RegExp(r'\S+'), (m) {
    final t = m.group(0)!;
    return isChordToken(t)
        ? transposeChord(t, steps, preferFlat: preferFlat)
        : t;
  });
}

/// Transpose label nada dasar, mis. "1=G" -> "1=A", "1=E/F" -> "1=F#/G".
String transposeKey(String key, int steps, {bool preferFlat = false}) {
  if (steps % 12 == 0 || key.isEmpty) return key;
  final prefixMatch = RegExp(r'^(1\s*=\s*)?').firstMatch(key)!;
  final prefix = prefixMatch.group(0)!;
  final body = key.substring(prefix.length);
  final parts = body.split('/').map((p) {
    final t = p.trim();
    return isChordToken(t)
        ? transposeChord(t, steps, preferFlat: preferFlat)
        : t;
  });
  return prefix + parts.join('/');
}

/// Pakai nama mol (Bb, Eb) kalau nada dasar asli memakai mol.
bool keyPrefersFlat(String key) =>
    RegExp(r'(?<=[A-G])(b|es)', caseSensitive: true).hasMatch(key);

/// Ambil lirik saja (buang baris chord) untuk pencarian.
String lyricsOnly(String text) =>
    text.split('\n').where((l) => !isChordLine(l)).join(' ');

// ---------------------------------------------------------------------------
// ChordPro inline: "[G]Ada satu so[Am]batku"
// ---------------------------------------------------------------------------

/// Satu potongan lirik dengan chord (boleh kosong) tepat di atas huruf pertamanya.
class ChordPiece {
  final String? chord;
  final String text;
  const ChordPiece(this.chord, this.text);
}

/// Satu baris lagu, dipecah per kata supaya bisa dibungkus (wrap) di layar sempit
/// tanpa merusak posisi chord.
class SheetLine {
  /// Daftar kata; tiap kata berisi satu atau lebih potongan.
  final List<List<ChordPiece>> words;

  /// Label bagian seperti "Reff" kalau baris diawali "Reff :".
  final String? label;
  final bool hasChords;

  const SheetLine(this.words, {this.label, required this.hasChords});

  bool get isEmpty => words.isEmpty;
}

final _labelPrefix = RegExp(
  r'^\s*(reff?|refrein|chorus|intro|interlude|bridge|coda|ending|int)\s*[:.]\s*',
  caseSensitive: false,
);

SheetLine parseChordProLine(
  String raw,
  int transpose, {
  bool preferFlat = false,
}) {
  var line = raw.trimRight();
  String? label;
  final m = _labelPrefix.firstMatch(line);
  if (m != null) {
    final word = m.group(1)!.toLowerCase();
    label = word.startsWith('ref') ? 'Reff' : _cap(word);
    line = line.substring(m.end);
  }

  final words = <List<ChordPiece>>[];
  var current = <ChordPiece>[];
  String? pendingChord;
  final buf = StringBuffer();
  var hasChords = false;

  void flushPiece() {
    if (pendingChord != null || buf.isNotEmpty) {
      current.add(ChordPiece(pendingChord, buf.toString()));
    }
    pendingChord = null;
    buf.clear();
  }

  void flushWord() {
    flushPiece();
    if (current.isNotEmpty) words.add(current);
    current = <ChordPiece>[];
  }

  var i = 0;
  while (i < line.length) {
    final c = line[i];
    if (c == '[') {
      final end = line.indexOf(']', i);
      if (end > i) {
        flushPiece();
        final name = line.substring(i + 1, end);
        pendingChord = transposeChord(name, transpose, preferFlat: preferFlat);
        hasChords = true;
        i = end + 1;
        continue;
      }
    }
    if (c == ' ') {
      flushWord();
    } else {
      buf.write(c);
    }
    i++;
  }
  flushWord();

  return SheetLine(words, label: label, hasChords: hasChords);
}

String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
