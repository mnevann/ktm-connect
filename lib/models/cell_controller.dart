import 'package:flutter/foundation.dart';

import '../services/app_state.dart';
import '../services/group_service.dart';
import 'song.dart';
import 'styled_text.dart';

/// Daftar lagu sel yang bisa ditampilkan dan diubah oleh layar Sel.
/// Ada dua sumber: daftar pribadi di HP ini, dan daftar bersama grup sel.
abstract class CellListController implements Listenable {
  String get title;
  List<(Song, SongVersion)> get songs;
  int get itemCount;

  /// Hanya WL yang boleh mengubah daftar grup.
  bool get canEdit;

  /// Grup tempat lirik bisa diedit dan lagu tambahan disimpan. Kosong untuk
  /// daftar pribadi.
  GroupService? get lyricGroup;

  /// Lagu tambahan di luar Buku Camping.
  List<Song> get extraSongs;

  /// Lirik yang ditulis/diedit untuk lagu ini, atau null kalau masih asli.
  LyricDoc? editedLyric(Song song, SongVersion version);

  bool contains(String songId);
  Future<void> toggle(String songId, {int versionIndex = 0});
  Future<void> remove(String songId);
  Future<void> move(int oldIndex, int newIndex);
  Future<void> setTitle(String title);
  Future<void> clear();
}

/// Daftar lagu sel pribadi yang tersimpan di HP.
class LocalCellController implements CellListController {
  LocalCellController(this.state);
  final AppState state;

  @override
  void addListener(VoidCallback l) => state.addListener(l);
  @override
  void removeListener(VoidCallback l) => state.removeListener(l);

  @override
  String get title => state.cell.title;
  @override
  List<(Song, SongVersion)> get songs => state.cellSongs;
  @override
  int get itemCount => state.cell.items.length;
  @override
  bool get canEdit => true;
  @override
  GroupService? get lyricGroup => null;
  @override
  List<Song> get extraSongs => const [];
  @override
  LyricDoc? editedLyric(Song song, SongVersion version) => null;
  @override
  bool contains(String songId) => state.inCell(songId);
  @override
  Future<void> toggle(String songId, {int versionIndex = 0}) =>
      state.toggleCell(songId, versionIndex: versionIndex);
  @override
  Future<void> remove(String songId) => state.removeFromCell(songId);
  @override
  Future<void> move(int oldIndex, int newIndex) =>
      state.moveCellItem(oldIndex, newIndex);
  @override
  Future<void> setTitle(String title) => state.setCellTitle(title);
  @override
  Future<void> clear() => state.clearCell();
}
