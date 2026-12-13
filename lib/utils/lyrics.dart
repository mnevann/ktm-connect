/// Mengubah teks lagu (dengan chord) menjadi lirik saja untuk anggota sel.
///
/// Format mengikuti contoh PDF lagu sel:
/// - chord dihapus, baris yang isinya hanya chord dibuang
/// - "Reff :" ditulis "Reff:" di baris sendiri, diawali satu baris kosong
/// - baris kosong berturut-turut dirapatkan jadi satu
library;

final _chord = RegExp(r'\[[^\]]*\]');
final _label = RegExp(
  r'^\s*(reff?|refrein|chorus|bridge|intro|interlude|coda|ending|int)\s*[:.]\s*',
  caseSensitive: false,
);
const _keepLabels = {'reff', 'ref', 'refrein', 'chorus', 'bridge'};

List<String> lyricLines(String chordPro) {
  final out = <String>[];

  void blank() {
    if (out.isNotEmpty && out.last.isNotEmpty) out.add('');
  }

  for (final raw in chordPro.split('\n')) {
    final hadChord = raw.contains('[');
    var line = raw
        .replaceAll(_chord, '')
        .replaceAll(' ', ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    line = _tidy(line);

    final m = _label.firstMatch(line);
    if (m != null) {
      final word = m.group(1)!.toLowerCase();
      line = line.substring(m.end).trim();
      if (_keepLabels.contains(word)) {
        blank();
        out.add(word.startsWith('ref') ? 'Reff:' : '${_cap(word)}:');
      }
    }

    if (line.isEmpty) {
      // baris yang tadinya hanya berisi chord tidak meninggalkan baris kosong
      if (!hadChord) blank();
      continue;
    }
    // sisa tanda baca tanpa huruf (mis. "...." dari intro) tidak perlu
    if (!RegExp(r'[A-Za-z0-9]').hasMatch(line)) continue;
    out.add(line);
  }

  while (out.isNotEmpty && out.first.isEmpty) {
    out.removeAt(0);
  }
  while (out.isNotEmpty && out.last.isEmpty) {
    out.removeLast();
  }
  return out;
}

/// Merapikan sisa penanda dari buku chord:
/// - "→ reff" / "→ back to ..." (petunjuk pemain musik) dibuang
/// - suku kata yang dipisah untuk chord ("bersu - ka") disambung lagi
/// - spasi sebelum tanda baca dibuang
String _tidy(String s) {
  s = s.replaceAll(RegExp('\\s*[\uf0e0\uf0e8].*\$'), '');
  s = s.replaceAllMapped(
    RegExp(r'(\p{L}) ?- (\p{L})', unicode: true),
    (m) => '${m[1]}${m[2]}',
  );
  // "sege-nap", "s'ga-lanya" -> disambung; "sama-sama", "kepada-Mu" tetap.
  final hyphen = RegExp("([\\p{L}'\u2019]+)-(\\p{Ll}+)", unicode: true);
  for (var guard = 0; guard < 8 && hyphen.hasMatch(s); guard++) {
    final before = s;
    s = s.replaceAllMapped(hyphen, (m) {
      final left = m[1]!, right = m[2]!;
      return _isReduplication(left, right) ? m[0]! : '$left$right';
    });
    if (s == before) break;
  }
  s = s.replaceAllMapped(
    RegExp('(\\p{Ll})\u2026 (\\p{Ll})', unicode: true),
    (m) => '${m[1]}${m[2]}',
  );
  s = s.replaceAllMapped(RegExp(r' +([,.!?;:])'), (m) => m[1]!);
  return s.trim();
}

/// Kata ulang (sama-sama, selama-lamanya) punya potongan kata yang sama.
bool _isReduplication(String left, String right) {
  final a = left.toLowerCase(), b = right.toLowerCase();
  if (a.length < 3 || b.length < 3) return a == b;
  // dua kata utuh seperti "ombang-ambing", kecuali akhiran (-kan, -nya, ...)
  if (a.length >= 5 &&
      b.length >= 5 &&
      !RegExp(r'^(kan|nya|ku|mu|lah|an)').hasMatch(b)) {
    return true;
  }
  for (var i = 0; i + 3 <= b.length; i++) {
    if (a.contains(b.substring(i, i + 3))) return true;
  }
  return false;
}

String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
