import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/song.dart';

class SongCatalog {
  final String name;
  final List<Song> songs;

  const SongCatalog({required this.name, required this.songs});
}

/// Membaca katalog lagu dari asset JSON (offline).
class SongRepository {
  static const _assetPath = 'assets/data/katalog-lagu-camping.json';

  SongCatalog? _cache;

  Future<SongCatalog> load() async {
    if (_cache != null) return _cache!;
    final raw = await rootBundle.loadString(_assetPath);
    final json = jsonDecode(raw) as Map<String, dynamic>;
    final songs =
        (json['songs'] as List)
            .map((e) => Song.fromJson(e as Map<String, dynamic>))
            .toList()
          ..sort((a, b) => a.title.compareTo(b.title));
    return _cache = SongCatalog(
      name: json['catalog'] as String? ?? 'Katalog Lagu',
      songs: songs,
    );
  }

  /// Cari berdasarkan judul dulu, lalu potongan lirik.
  static List<Song> search(List<Song> songs, String query) {
    final q = normalizeForSearch(query);
    if (q.isEmpty) return songs;
    final byTitle = <Song>[];
    final byLyric = <Song>[];
    for (final s in songs) {
      if (s.searchTitle.contains(q)) {
        byTitle.add(s);
      } else if (s.searchLyrics.contains(q)) {
        byLyric.add(s);
      }
    }
    return [...byTitle, ...byLyric];
  }
}
