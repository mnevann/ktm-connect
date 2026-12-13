import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/server_config.dart';
import '../models/cell_controller.dart';
import '../models/cell_list.dart';
import '../models/group.dart';
import '../models/song.dart';
import 'app_state.dart';

/// Grup sel yang tersambung lewat server: anggota, role, dan daftar lagu
/// bersama yang berubah langsung (realtime) di semua HP.
class GroupService extends ChangeNotifier {
  GroupService(this.app);

  final AppState app;

  static const _groupKey = 'group_id';
  static const _nameKey = 'group_display_name';

  bool get configured => serverConfigured;
  SupabaseClient get _db => Supabase.instance.client;

  late SharedPreferences _prefs;
  bool loading = false;
  String? error;

  CellGroup? group;
  List<GroupMember> members = const [];
  CellList setlist = CellList.empty();
  String savedName = '';

  RealtimeChannel? _channel;

  String? get myUserId => configured ? _db.auth.currentUser?.id : null;

  GroupMember? get me {
    final id = myUserId;
    for (final m in members) {
      if (m.userId == id) return m;
    }
    return null;
  }

  Set<CellRole> get myRoles => me?.roles ?? const {};
  bool get isWL => myRoles.contains(CellRole.wl);
  bool get isMusician => myRoles.contains(CellRole.musician);
  bool get isIntercessor => myRoles.contains(CellRole.intercessor);
  bool get joined => group != null;

  static Future<void> initServer() async {
    if (!serverConfigured) return;
    await Supabase.initialize(
      url: supabaseUrl,
      publishableKey: supabaseAnonKey,
    );
  }

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    savedName = _prefs.getString(_nameKey) ?? '';
    final gid = _prefs.getString(_groupKey);
    if (!configured || gid == null) return;
    if (_db.auth.currentUser == null) {
      // Sesi hilang (mis. data browser dihapus): minta gabung lagi.
      await _prefs.remove(_groupKey);
      return;
    }
    await _open(gid);
  }

  Future<void> _ensureSession() async {
    if (_db.auth.currentUser == null) {
      await _db.auth.signInAnonymously();
    }
  }

  /// Gabung grup dengan kode undangan. Mengembalikan pesan error, atau null.
  Future<String?> join(String code, String name) async {
    if (!configured) return 'Server grup belum disiapkan.';
    loading = true;
    error = null;
    notifyListeners();
    try {
      await _ensureSession();
      Future<dynamic> call() => _db.rpc(
        'join_group',
        params: {'code': code.trim(), 'name': name.trim()},
      );
      dynamic gid;
      try {
        gid = await call();
      } catch (_) {
        // Sesi lama tidak berlaku lagi: buat sesi baru lalu coba sekali lagi.
        try {
          await _db.auth.signOut();
        } catch (_) {}
        await _db.auth.signInAnonymously();
        gid = await call();
      }
      if (gid == null) {
        return 'Kode undangan tidak ditemukan. Cek lagi ke admin sel.';
      }
      await _prefs.setString(_groupKey, gid as String);
      await _prefs.setString(_nameKey, name.trim());
      savedName = name.trim();
      await _open(gid);
      return null;
    } catch (e) {
      return 'Gagal tersambung ke server. Cek internet lalu coba lagi.';
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> _open(String gid) async {
    try {
      await reload(gid);
      _subscribe(gid);
    } catch (e) {
      error = 'Tidak bisa memuat grup. Tarik ke bawah untuk coba lagi.';
      notifyListeners();
    }
  }

  Future<void> reload([String? gid]) async {
    gid ??= group?.id;
    if (gid == null) return;
    final g = await _db.from('groups').select().eq('id', gid).maybeSingle();
    if (g == null) {
      // Sudah bukan anggota.
      await _forget();
      return;
    }
    group = CellGroup.fromJson(g);
    await _loadMembers(gid);
    await _loadSetlist(gid);
    error = null;
    notifyListeners();
  }

  Future<void> _loadMembers(String gid) async {
    final rows = await _db
        .from('members')
        .select()
        .eq('group_id', gid)
        .order('joined_at');
    members = rows.map(GroupMember.fromJson).toList();
  }

  Future<void> _loadSetlist(String gid) async {
    final row = await _db
        .from('setlists')
        .select()
        .eq('group_id', gid)
        .maybeSingle();
    setlist = _setlistFrom(row);
  }

  CellList _setlistFrom(Map<String, dynamic>? row) {
    if (row == null) return CellList.empty();
    final items = (row['items'] as List? ?? const [])
        .map((e) => CellItem.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    final title = (row['title'] as String?)?.trim() ?? '';
    return CellList(
      title: title.isEmpty ? defaultCellTitle(DateTime.now()) : title,
      items: items,
    );
  }

  void _subscribe(String gid) {
    _channel?.unsubscribe();
    final filter = PostgresChangeFilter(
      type: PostgresChangeFilterType.eq,
      column: 'group_id',
      value: gid,
    );
    _channel = _db
        .channel('group-$gid')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'members',
          filter: filter,
          callback: (_) async {
            await _loadMembers(gid);
            notifyListeners();
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'setlists',
          filter: filter,
          callback: (p) {
            setlist = _setlistFrom(p.newRecord.isEmpty ? null : p.newRecord);
            notifyListeners();
          },
        )
        .subscribe((status, _) {
          // Setelah tersambung lagi, ambil data terbaru.
          if (status == RealtimeSubscribeStatus.subscribed) {
            unawaited(reload(gid).catchError((_) {}));
          }
        });
  }

  // --- Role --------------------------------------------------------------

  Future<void> setRoles(String userId, Set<CellRole> roles) async {
    final gid = group?.id;
    if (gid == null) return;
    members = [
      for (final m in members)
        m.userId == userId
            ? GroupMember(userId: m.userId, name: m.name, roles: roles)
            : m,
    ];
    notifyListeners();
    await _db
        .from('members')
        .update({'roles': roles.map((r) => r.id).toList()})
        .eq('group_id', gid)
        .eq('user_id', userId);
  }

  Future<void> rename(String name) async {
    final gid = group?.id;
    final uid = myUserId;
    if (gid == null || uid == null || name.trim().isEmpty) return;
    savedName = name.trim();
    await _prefs.setString(_nameKey, savedName);
    await _db
        .from('members')
        .update({'display_name': savedName})
        .eq('group_id', gid)
        .eq('user_id', uid);
  }

  // --- Daftar lagu bersama -----------------------------------------------

  Future<void> saveSetlist(CellList next) async {
    final gid = group?.id;
    if (gid == null) return;
    setlist = next;
    notifyListeners();
    await _db.from('setlists').upsert({
      'group_id': gid,
      'title': next.title,
      'items': next.items.map((i) => i.toJson()).toList(),
      'updated_by': savedName,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  // --- Keluar ------------------------------------------------------------

  Future<void> leave() async {
    final gid = group?.id;
    final uid = myUserId;
    if (gid != null && uid != null) {
      try {
        await _db
            .from('members')
            .delete()
            .eq('group_id', gid)
            .eq('user_id', uid);
      } catch (_) {}
    }
    await _forget();
  }

  Future<void> _forget() async {
    await _channel?.unsubscribe();
    _channel = null;
    group = null;
    members = const [];
    setlist = CellList.empty();
    await _prefs.remove(_groupKey);
    notifyListeners();
  }

  @override
  void dispose() {
    _channel?.unsubscribe();
    super.dispose();
  }
}

/// Daftar lagu bersama grup, dipakai oleh layar Sel. Hanya WL yang bisa ubah.
class GroupCellController implements CellListController {
  GroupCellController(this.group);
  final GroupService group;

  AppState get _app => group.app;

  @override
  void addListener(VoidCallback l) => group.addListener(l);
  @override
  void removeListener(VoidCallback l) => group.removeListener(l);

  @override
  String get title => group.setlist.title;

  @override
  List<(Song, SongVersion)> get songs => [
    for (final item in group.setlist.items)
      if (_app.songById(item.songId) case final song?)
        (
          song,
          song.versions[item.versionIndex.clamp(0, song.versions.length - 1)],
        ),
  ];

  @override
  int get itemCount => group.setlist.items.length;

  @override
  bool get canEdit => group.isWL;

  @override
  bool contains(String songId) =>
      group.setlist.items.any((i) => i.songId == songId);

  @override
  Future<void> toggle(String songId, {int versionIndex = 0}) {
    final items = [...group.setlist.items];
    final at = items.indexWhere((i) => i.songId == songId);
    if (at >= 0) {
      items.removeAt(at);
    } else {
      items.add(CellItem(songId, versionIndex));
    }
    return group.saveSetlist(group.setlist.copyWith(items: items));
  }

  @override
  Future<void> remove(String songId) => group.saveSetlist(
    group.setlist.copyWith(
      items: group.setlist.items.where((i) => i.songId != songId).toList(),
    ),
  );

  @override
  Future<void> move(int oldIndex, int newIndex) {
    final items = [...group.setlist.items];
    final item = items.removeAt(oldIndex);
    items.insert(newIndex.clamp(0, items.length), item);
    return group.saveSetlist(group.setlist.copyWith(items: items));
  }

  @override
  Future<void> setTitle(String title) =>
      group.saveSetlist(group.setlist.copyWith(title: title));

  @override
  Future<void> clear() =>
      group.saveSetlist(group.setlist.copyWith(items: const []));
}
