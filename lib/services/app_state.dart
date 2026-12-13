import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/song_repository.dart';
import '../models/cell_list.dart';
import '../models/song.dart';
import 'group_service.dart';

/// State aplikasi sederhana (ChangeNotifier): katalog, favorit, ukuran font.
/// Semua disimpan lokal di perangkat.
class AppState extends ChangeNotifier {
  AppState({SongRepository? repository})
    : _repository = repository ?? SongRepository();

  static const _favKey = 'favorites';
  static const _fontKey = 'lyric_font_size';
  static const _cellKey = 'cell_list';
  static const _transposeKey = 'musician_transpose';

  final SongRepository _repository;

  /// Grup sel yang tersambung lewat server.
  late final GroupService group = GroupService(this);
  late SharedPreferences _prefs;

  List<Song> songs = const [];
  String catalogName = '';
  Set<String> _favorites = {};
  double lyricFontSize = 17;
  bool loaded = false;

  /// Daftar lagu untuk kegiatan sel.
  CellList cell = CellList.empty();
  final Map<String, Song> _byId = {};

  /// Transpose tiap lagu di halaman Pemusik (disimpan per lagu).
  Map<String, int> _transpose = {};

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    final catalog = await _repository.load();
    songs = catalog.songs;
    catalogName = catalog.name;
    _favorites = (_prefs.getStringList(_favKey) ?? const []).toSet();
    lyricFontSize = _prefs.getDouble(_fontKey) ?? 17;
    _byId
      ..clear()
      ..addEntries(songs.map((s) => MapEntry(s.id, s)));
    cell = CellList.decode(_prefs.getString(_cellKey));
    try {
      final raw = _prefs.getString(_transposeKey);
      _transpose = raw == null
          ? {}
          : (jsonDecode(raw) as Map<String, dynamic>).map(
              (k, v) => MapEntry(k, (v as num).toInt()),
            );
    } catch (_) {
      _transpose = {};
    }
    loaded = true;
    notifyListeners();
    try {
      await group.init();
    } catch (e) {
      debugPrint('Grup sel gagal dimuat: $e');
    }
  }

  bool isFavorite(String id) => _favorites.contains(id);

  List<Song> get favoriteSongs =>
      songs.where((s) => _favorites.contains(s.id)).toList();

  Future<void> toggleFavorite(String id) async {
    if (!_favorites.remove(id)) _favorites.add(id);
    notifyListeners();
    await _prefs.setStringList(_favKey, _favorites.toList());
  }

  Future<void> setLyricFontSize(double size) async {
    lyricFontSize = size.clamp(12, 32).toDouble();
    notifyListeners();
    await _prefs.setDouble(_fontKey, lyricFontSize);
  }

  // ---------------------------------------------------------------------------
  // Lagu untuk kegiatan sel
  // ---------------------------------------------------------------------------

  Song? songById(String id) => _byId[id];

  /// Lagu-lagu sel yang ada di katalog, sesuai urutan.
  List<(Song, SongVersion)> get cellSongs => [
    for (final item in cell.items)
      if (_byId[item.songId] case final song?)
        (
          song,
          song.versions[item.versionIndex.clamp(0, song.versions.length - 1)],
        ),
  ];

  bool inCell(String songId) => cell.items.any((i) => i.songId == songId);

  Future<void> _saveCell() async {
    notifyListeners();
    await _prefs.setString(_cellKey, cell.encode());
  }

  Future<void> addToCell(String songId, {int versionIndex = 0}) async {
    if (inCell(songId)) return;
    cell = cell.copyWith(
      items: [...cell.items, CellItem(songId, versionIndex)],
    );
    await _saveCell();
  }

  Future<void> removeFromCell(String songId) async {
    cell = cell.copyWith(
      items: cell.items.where((i) => i.songId != songId).toList(),
    );
    await _saveCell();
  }

  Future<void> toggleCell(String songId, {int versionIndex = 0}) =>
      inCell(songId)
      ? removeFromCell(songId)
      : addToCell(songId, versionIndex: versionIndex);

  Future<void> moveCellItem(int oldIndex, int newIndex) async {
    final items = [...cell.items];
    final item = items.removeAt(oldIndex);
    items.insert(newIndex.clamp(0, items.length), item);
    cell = cell.copyWith(items: items);
    await _saveCell();
  }

  Future<void> setCellTitle(String title) async {
    cell = cell.copyWith(title: title);
    await _saveCell();
  }

  Future<void> clearCell() async {
    cell = cell.copyWith(items: const []);
    await _saveCell();
  }

  // ---------------------------------------------------------------------------
  // Transpose per lagu untuk Pemusik
  // ---------------------------------------------------------------------------

  int transposeFor(String songId) => _transpose[songId] ?? 0;

  Future<void> setTranspose(String songId, int value) async {
    final v = ((value % 12) + 12) % 12;
    final normalized = v > 6 ? v - 12 : v; // -5..+6
    if (normalized == 0) {
      _transpose.remove(songId);
    } else {
      _transpose[songId] = normalized;
    }
    notifyListeners();
    await _prefs.setString(_transposeKey, jsonEncode(_transpose));
  }
}
