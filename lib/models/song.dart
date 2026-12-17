import '../utils/chord_utils.dart';

class SongSource {
  final String book;
  final int bookNo;
  final int number;
  final String section;
  final bool tambahan;

  const SongSource({
    required this.book,
    required this.bookNo,
    required this.number,
    required this.section,
    required this.tambahan,
  });

  factory SongSource.fromJson(Map<String, dynamic> j) => SongSource(
    book: j['book'] as String? ?? '',
    bookNo: (j['book_no'] as num?)?.toInt() ?? 0,
    number: (j['number'] as num?)?.toInt() ?? 0,
    section: j['section'] as String? ?? '',
    tambahan: j['tambahan'] as bool? ?? false,
  );

  String get jilid => bookNo == 2 ? 'II' : 'I';
  String get numberLabel => '${tambahan ? 'T' : ''}$number';

  /// Contoh: "Jilid I · 8" atau "Jilid II · T3".
  String get shortLabel => 'Jilid $jilid · $numberLabel';
}

class SongVersion {
  final List<String> sources;
  final String key;
  final String? style;
  final String text;

  /// Teks dengan chord inline, mis. "[G]Ada satu so[Am]batku".
  /// Posisi chord disejajarkan dari koordinat PDF asli.
  final String chordPro;

  const SongVersion({
    required this.sources,
    required this.key,
    required this.style,
    required this.text,
    required this.chordPro,
  });

  factory SongVersion.fromJson(Map<String, dynamic> j) => SongVersion(
    sources: (j['sources'] as List? ?? []).cast<String>(),
    key: j['key'] as String? ?? '',
    style: j['style'] as String?,
    text: j['text'] as String? ?? '',
    chordPro: j['chordpro'] as String? ?? j['text'] as String? ?? '',
  );

  /// "Jilid I #8" -> "Jilid I · 8"
  String get label => sources
      .map((s) => s.replaceAll('Buku Camping ', '').replaceAll(' #', ' · '))
      .join(', ');
}

class Song {
  final String id;
  final String title;
  final List<String> altTitles;
  final List<SongSource> sources;
  final List<SongVersion> versions;
  final List<String> notes;

  /// Lagu tambahan milik satu Sel, bukan dari Buku Camping.
  final bool extra;

  /// Judul dengan huruf kapital di awal kata ("Ada Satu Sobatku").
  final String displayTitle;
  final String category;

  /// Teks yang sudah dinormalisasi untuk pencarian (judul + lirik tanpa chord).
  final String searchTitle;
  final String searchLyrics;

  Song({
    required this.id,
    required this.title,
    required this.altTitles,
    required this.sources,
    required this.versions,
    required this.notes,
    this.extra = false,
  }) : displayTitle = extra ? title : titleCase(title),
       category = extra
           ? 'Tambahan'
           : categoryFor(sources.isNotEmpty ? sources.first.section : ''),
       searchTitle = normalizeForSearch([title, ...altTitles].join(' ')),
       searchLyrics = normalizeForSearch(
         versions.map((v) => lyricsOnly(v.text)).join(' '),
       );

  factory Song.fromJson(Map<String, dynamic> j) => Song(
    id: j['id'] as String,
    title: j['title'] as String? ?? '',
    altTitles: (j['alt_titles'] as List? ?? []).cast<String>(),
    sources: (j['sources'] as List? ?? [])
        .map((e) => SongSource.fromJson(e as Map<String, dynamic>))
        .toList(),
    versions: (j['versions'] as List? ?? [])
        .map((e) => SongVersion.fromJson(e as Map<String, dynamic>))
        .toList(),
    notes: (j['notes'] as List? ?? []).cast<String>(),
  );

  String get sourceLabel =>
      extra ? 'Khusus Sel ini' : sources.map((s) => s.shortLabel).join('  ·  ');
  String get firstKey => versions.isNotEmpty ? versions.first.key : '';
}

/// Huruf kecil, buang apostrof dan tanda baca, rapatkan spasi.
String normalizeForSearch(String s) => s
    .toLowerCase()
    .replaceAll(RegExp(r"[’'`‘]"), '')
    .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

const _keepUpper = {'II', 'III', 'IV', 'KTM', 'OMK'};

String titleCase(String s) => s
    .split(' ')
    .map((w) {
      if (w.isEmpty || _keepUpper.contains(w)) return w;
      final lower = w.toLowerCase();
      final i = lower.indexOf(RegExp(r'[a-z0-9]'));
      if (i < 0) return lower;
      return lower.substring(0, i) +
          lower[i].toUpperCase() +
          lower.substring(i + 1);
    })
    .join(' ');

/// Kategori ringkas dari nama bagian di buku.
String categoryFor(String section) {
  final s = section.toUpperCase();
  if (s.contains('PENYEMBAHAN')) return 'Penyembahan';
  if (s.contains('PUJIAN')) return 'Pujian';
  if (s.contains('ROH KUDUS')) return 'Roh Kudus';
  if (s.contains('KOMUNI')) return 'Komuni';
  if (s.contains('TAIZE')) return 'Taizé';
  if (s.contains('SYUKUR')) return 'Syukur';
  if (s.contains('PERSEMBAHAN')) return 'Persembahan';
  if (s.contains('PERTOBATAN')) return 'Pertobatan';
  if (s.contains('FIRMAN')) return 'Firman';
  if (s.contains('MARIA') || s.contains('KUDUS')) return 'Maria & Orang Kudus';
  if (s.contains('PANGGILAN') || s.contains('PERUTUSAN')) return 'Perutusan';
  if (s.contains('DAMAI')) return 'Damai & Kasih';
  if (s.contains('ALTERNATIF')) return 'Alternatif';
  if (s.contains('TAMBAHAN')) return 'Tambahan';
  return 'Lainnya';
}
