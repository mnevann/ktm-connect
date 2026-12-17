import '../utils/chord_utils.dart';

/// Pilihan warna teks di editor lirik. Nilainya ARGB, dipakai di layar dan PDF.
enum LyricColor {
  normal('Standar', null),
  brown('Cokelat', 0xFF543822),
  brownSoft('Cokelat muda', 0xFF7A5A40),
  gold('Emas', 0xFF8A6B3C),
  red('Merah', 0xFFB3261E);

  const LyricColor(this.label, this.argb);
  final String label;

  /// Kosong = warna bawaan (hitam di PDF, cokelat tua di layar).
  final int? argb;
}

/// Gaya satu huruf, disimpan sebagai bit: tebal, garis bawah, lalu warna.
class LyricStyle {
  LyricStyle._();
  static const plain = 0;
  static const bold = 1;
  static const underline = 2;
  static const _colorShift = 2;

  static int of({
    bool bold = false,
    bool underline = false,
    LyricColor color = LyricColor.normal,
  }) =>
      (bold ? LyricStyle.bold : 0) |
      (underline ? LyricStyle.underline : 0) |
      (color.index << _colorShift);

  static LyricColor colorOf(int style) =>
      LyricColor.values[(style >> _colorShift) % LyricColor.values.length];

  static int withColor(int style, LyricColor c) =>
      (style & (bold | underline)) | (c.index << _colorShift);
}

/// Potongan teks yang gayanya sama.
class StyledRun {
  final String text;
  final int style;
  const StyledRun(this.text, this.style);

  bool get bold => style & LyricStyle.bold != 0;
  bool get underline => style & LyricStyle.underline != 0;
  LyricColor get color => LyricStyle.colorOf(style);
}

/// Teks dengan gaya per huruf (`styles.length == text.length`).
class StyledText {
  final String text;
  final List<int> styles;

  StyledText(this.text, this.styles) : assert(text.length == styles.length);

  factory StyledText.plain(String text, [int style = LyricStyle.plain]) =>
      StyledText(text, List.filled(text.length, style, growable: true));

  bool get isBlank => text.trim().isEmpty;
  bool get hasStyle => styles.any((s) => s != LyricStyle.plain);

  List<StyledRun> get runs {
    final out = <StyledRun>[];
    var from = 0;
    for (var i = 1; i <= text.length; i++) {
      if (i == text.length || styles[i] != styles[from]) {
        out.add(StyledRun(text.substring(from, i), styles[from]));
        from = i;
      }
    }
    return out;
  }

  StyledText range(int start, int end) =>
      StyledText(text.substring(start, end), styles.sublist(start, end));

  StyledText trim() {
    final left = text.length - text.trimLeft().length;
    final right = text.trimRight().length;
    return right <= left ? StyledText.plain('') : range(left, right);
  }

  List<StyledText> get lines {
    final out = <StyledText>[];
    var from = 0;
    for (var i = 0; i <= text.length; i++) {
      if (i == text.length || text[i] == '\n') {
        out.add(range(from, i));
        from = i + 1;
      }
    }
    return out;
  }

  List<Map<String, dynamic>> toJson() => [
    for (final r in runs)
      {
        't': r.text,
        if (r.bold) 'b': true,
        if (r.underline) 'u': true,
        if (r.color != LyricColor.normal) 'c': r.color.name,
      },
  ];

  factory StyledText.fromJson(Object? json) {
    final text = StringBuffer();
    final styles = <int>[];
    for (final e in json is List ? json : const []) {
      if (e is! Map) continue;
      final t = '${e['t'] ?? ''}';
      text.write(t);
      final style = LyricStyle.of(
        bold: e['b'] == true,
        underline: e['u'] == true,
        color: LyricColor.values.asNameMap()[e['c']] ?? LyricColor.normal,
      );
      styles.addAll(List.filled(t.length, style));
    }
    return StyledText(text.toString(), styles);
  }
}

/// Lirik satu lagu yang ditulis atau diedit di Sel.
class LyricDoc {
  final StyledText title;
  final StyledText body;
  const LyricDoc(this.title, this.body);

  /// Titik awal editor: sama dengan bentuk lirik dan PDF yang sudah ada.
  factory LyricDoc.initial(String title, List<String> lines) => LyricDoc(
    StyledText.plain(title, titleStyle),
    StyledText.plain(lines.join('\n')),
  );

  static final titleStyle = LyricStyle.of(bold: true, underline: true);

  Map<String, dynamic> toJson() => {
    'title': title.toJson(),
    'body': body.toJson(),
  };

  factory LyricDoc.fromJson(Object? json) {
    final j = json is Map ? json : const {};
    return LyricDoc(
      StyledText.fromJson(j['title']),
      StyledText.fromJson(j['body']),
    );
  }

  /// Baris lirik untuk layar dan PDF. Chord seperti [G] dibuang, dan baris
  /// yang isinya hanya chord tidak ikut.
  List<StyledText> get lyricLines {
    final out = <StyledText>[];
    for (final line in body.lines) {
      final clean = _withoutChords(line);
      if (clean == null) continue;
      if (clean.isBlank && out.isEmpty) continue;
      out.add(clean);
    }
    while (out.isNotEmpty && out.last.isBlank) {
      out.removeLast();
    }
    return out;
  }
}

final _bracket = RegExp(r'\[([^\]\n]*)\]');

StyledText? _withoutChords(StyledText line) {
  final matches = _bracket
      .allMatches(line.text)
      .where((m) => isChordToken(m[1]!.trim()))
      .toList();
  if (matches.isEmpty) return line.trim();
  final text = StringBuffer();
  final styles = <int>[];
  var skipTo = 0;
  var next = 0;
  for (var i = 0; i < line.text.length; i++) {
    if (next < matches.length && matches[next].start == i) {
      skipTo = matches[next].end;
      next++;
    }
    if (i < skipTo) continue;
    final ch = line.text[i];
    // Spasi dobel bekas chord dirapatkan.
    if (ch == ' ' && (text.isEmpty || text.toString().endsWith(' '))) continue;
    text.write(ch);
    styles.add(line.styles[i]);
  }
  final clean = StyledText(text.toString(), styles).trim();
  return clean.isBlank ? null : clean;
}

/// Satu baris tabel `group_lyrics`: lirik lagu buku yang diedit untuk Sel ini,
/// atau lagu tambahan di luar Jilid I/II.
class GroupLyric {
  final String songId;
  final int versionIndex;
  final bool extra;
  final String songKey;
  final LyricDoc doc;

  const GroupLyric({
    required this.songId,
    required this.versionIndex,
    required this.extra,
    required this.songKey,
    required this.doc,
  });

  factory GroupLyric.fromJson(Map<String, dynamic> j) => GroupLyric(
    songId: j['song_id'] as String,
    versionIndex: (j['version_index'] as num?)?.toInt() ?? 0,
    extra: j['extra'] as bool? ?? false,
    songKey: j['song_key'] as String? ?? '',
    doc: LyricDoc.fromJson(j['doc']),
  );
}
