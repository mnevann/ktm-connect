import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/server_config.dart';
import '../models/cell_controller.dart';
import '../models/cell_list.dart';
import '../models/group.dart';
import '../models/song.dart';
import '../models/styled_text.dart';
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
  List<EvalPerson> evalPeople = const [];
  List<EvalEntry> evalEntries = const [];
  String savedName = '';

  /// Lirik yang diedit dan lagu tambahan milik Sel ini.
  List<GroupLyric> _lyrics = const [];
  List<Song> extraSongs = const [];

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
  MemberRank get myRank => me?.rank ?? MemberRank.member;

  /// Pelayan Sel atau Admin: boleh atur role anggota lain, evaluasi, dan
  /// mengeluarkan anggota.
  bool get isLeader => myRank != MemberRank.member;
  bool get isAdmin => myRank == MemberRank.admin;
  bool get canEditSetlist => isWL || isLeader;

  /// Boleh mengubah role tugas anggota ini?
  bool canEditRolesOf(GroupMember m) => m.userId == myUserId || isLeader;

  /// Boleh mengeluarkan anggota ini dari grup?
  bool canKick(GroupMember m) =>
      m.userId != myUserId &&
      (isAdmin || (isLeader && m.rank != MemberRank.admin));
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
    await _loadEval(gid);
    await _loadLyrics(gid);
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

  Future<void> _loadEval(String gid) async {
    final people = await _db
        .from('eval_people')
        .select()
        .eq('group_id', gid)
        .order('created_at');
    final entries = await _db
        .from('eval_entries')
        .select()
        .eq('group_id', gid)
        .order('task_date', ascending: false)
        .order('created_at', ascending: false);
    evalPeople = people.map(EvalPerson.fromJson).toList();
    evalEntries = entries.map(EvalEntry.fromJson).toList();
  }

  Future<void> _loadLyrics(String gid) async {
    final rows = await _db.from('group_lyrics').select().eq('group_id', gid);
    _setLyrics(rows.map(GroupLyric.fromJson).toList());
  }

  void _setLyrics(List<GroupLyric> next) {
    _lyrics = next;
    extraSongs = [
      for (final l in next)
        if (l.extra) _extraSong(l),
    ]..sort((a, b) => a.searchTitle.compareTo(b.searchTitle));
  }

  Song _extraSong(GroupLyric l) => Song(
    id: l.songId,
    title: l.doc.title.text.trim(),
    altTitles: const [],
    sources: const [],
    versions: [
      SongVersion(
        sources: const [],
        key: l.songKey,
        style: null,
        text: l.doc.lyricLines.map((e) => e.text).join('\n'),
        chordPro: l.doc.body.text.trim(),
      ),
    ],
    notes: const [],
    extra: true,
  );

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
            if (me == null) {
              // Dikeluarkan dari grup oleh Pelayan Sel / Admin.
              await _forget();
              return;
            }
            notifyListeners();
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'eval_people',
          filter: filter,
          callback: (_) => _refreshEval(gid),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'eval_entries',
          filter: filter,
          callback: (_) => _refreshEval(gid),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'group_lyrics',
          filter: filter,
          callback: (_) async {
            try {
              await _loadLyrics(gid);
              notifyListeners();
            } catch (_) {}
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

  Future<void> _refreshEval(String gid) async {
    try {
      await _loadEval(gid);
      notifyListeners();
    } catch (_) {}
  }

  // --- Role --------------------------------------------------------------

  Future<void> setRoles(String userId, Set<CellRole> roles) async {
    final gid = group?.id;
    if (gid == null) return;
    members = [
      for (final m in members)
        m.userId == userId ? m.copyWith(roles: roles) : m,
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

  // --- Pelayan Sel & Admin ---------------------------------------------

  /// Pakai kode role. Mengembalikan pesan untuk ditampilkan.
  Future<String> claimRank(String code) async {
    final gid = group?.id;
    if (gid == null || code.trim().isEmpty) return 'Isi kodenya dulu.';
    try {
      final res = await _db.rpc(
        'claim_rank',
        params: {'g': gid, 'code': code.trim()},
      );
      await _loadMembers(gid);
      notifyListeners();
      return switch (res) {
        'admin' => 'Kamu sekarang Admin.',
        'leader' => 'Kamu sekarang Pelayan Sel.',
        _ => 'Kode role tidak cocok.',
      };
    } catch (_) {
      return 'Gagal tersambung ke server. Coba lagi.';
    }
  }

  /// Admin: atur kedudukan anggota lain (Anggota / Pelayan Sel).
  /// Siapa pun boleh turun sendiri jadi Anggota.
  Future<void> setRank(String userId, MemberRank rank) async {
    final gid = group?.id;
    if (gid == null) return;
    await _db.rpc(
      'set_rank',
      params: {'g': gid, 'target': userId, 'new_rank': rank.id},
    );
    await _loadMembers(gid);
    notifyListeners();
  }

  /// Admin saja: lihat kode Pelayan Sel grup ini.
  Future<String?> leaderCode() async {
    final gid = group?.id;
    if (gid == null) return null;
    return await _db.rpc('get_leader_code', params: {'g': gid}) as String?;
  }

  /// Admin saja: ganti kode Pelayan Sel (kode lama tidak berlaku lagi).
  Future<String?> newLeaderCode() async {
    final gid = group?.id;
    if (gid == null) return null;
    return await _db.rpc('new_leader_code', params: {'g': gid}) as String?;
  }

  /// Pelayan Sel / Admin: keluarkan anggota dari grup.
  Future<void> kick(String userId) async {
    final gid = group?.id;
    if (gid == null) return;
    members = members.where((m) => m.userId != userId).toList();
    notifyListeners();
    await _db
        .from('members')
        .delete()
        .eq('group_id', gid)
        .eq('user_id', userId);
  }

  // --- Evaluasi ----------------------------------------------------------

  bool isStillMember(EvalPerson p) =>
      p.userId != null && members.any((m) => m.userId == p.userId);

  List<EvalEntry> entriesFor(String personId, [CellRole? task]) => [
    for (final e in evalEntries)
      if (e.personId == personId && (task == null || e.task == task)) e,
  ];

  Future<void> saveEval({
    String? id,
    required String personId,
    required CellRole task,
    required DateTime date,
    required String note,
  }) async {
    final gid = group?.id;
    if (gid == null) return;
    final row = {
      'group_id': gid,
      'person_id': personId,
      'task': task.id,
      'task_date': dateOnly(date),
      'note': note.trim(),
      'updated_by': savedName,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
    if (id == null) {
      await _db.from('eval_entries').insert(row);
    } else {
      await _db.from('eval_entries').update(row).eq('id', id);
    }
    await _refreshEval(gid);
  }

  Future<void> deleteEval(String id) async {
    final gid = group?.id;
    if (gid == null) return;
    evalEntries = evalEntries.where((e) => e.id != id).toList();
    notifyListeners();
    await _db.from('eval_entries').delete().eq('id', id);
  }

  /// Hapus nama dari evaluasi beserta semua catatannya (mis. nama dobel
  /// karena gabung ulang dari HP baru).
  Future<void> deleteEvalPerson(String personId) async {
    final gid = group?.id;
    if (gid == null) return;
    evalPeople = evalPeople.where((p) => p.id != personId).toList();
    evalEntries = evalEntries.where((e) => e.personId != personId).toList();
    notifyListeners();
    await _db.from('eval_people').delete().eq('id', personId);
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

  // --- Lirik Sel ---------------------------------------------------------

  Song? songById(String id) {
    for (final s in extraSongs) {
      if (s.id == id) return s;
    }
    return app.songById(id);
  }

  GroupLyric? lyricFor(String songId, int versionIndex) {
    for (final l in _lyrics) {
      if (l.songId == songId && l.versionIndex == versionIndex) return l;
    }
    return null;
  }

  bool _same(GroupLyric a, GroupLyric b) =>
      a.songId == b.songId && a.versionIndex == b.versionIndex;

  Future<void> saveLyric(GroupLyric l) async {
    final gid = group?.id;
    if (gid == null) throw StateError('belum gabung grup');
    await _db.from('group_lyrics').upsert({
      'group_id': gid,
      'song_id': l.songId,
      'version_index': l.versionIndex,
      'extra': l.extra,
      'song_key': l.songKey,
      'doc': l.doc.toJson(),
      'updated_by': savedName,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    });
    _setLyrics([
      for (final e in _lyrics)
        if (!_same(e, l)) e,
      l,
    ]);
    notifyListeners();
  }

  /// Hapus lagu tambahan (juga dari daftar), atau kembalikan lirik asli buku.
  Future<void> deleteLyric(GroupLyric l) async {
    final gid = group?.id;
    if (gid == null) throw StateError('belum gabung grup');
    await _db
        .from('group_lyrics')
        .delete()
        .eq('group_id', gid)
        .eq('song_id', l.songId)
        .eq('version_index', l.versionIndex);
    _setLyrics([
      for (final e in _lyrics)
        if (!_same(e, l)) e,
    ]);
    notifyListeners();
    if (l.extra && setlist.items.any((i) => i.songId == l.songId)) {
      await saveSetlist(
        setlist.copyWith(
          items: setlist.items.where((i) => i.songId != l.songId).toList(),
        ),
      );
    }
  }

  Future<void> addToSetlist(String songId) async {
    if (setlist.items.any((i) => i.songId == songId)) return;
    await saveSetlist(
      setlist.copyWith(items: [...setlist.items, CellItem(songId, 0)]),
    );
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
    evalPeople = const [];
    evalEntries = const [];
    _setLyrics(const []);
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

  @override
  void addListener(VoidCallback l) => group.addListener(l);
  @override
  void removeListener(VoidCallback l) => group.removeListener(l);

  @override
  String get title => group.setlist.title;

  @override
  List<(Song, SongVersion)> get songs => [
    for (final item in group.setlist.items)
      if (group.songById(item.songId) case final song?)
        (
          song,
          song.versions[item.versionIndex.clamp(0, song.versions.length - 1)],
        ),
  ];

  @override
  int get itemCount => group.setlist.items.length;

  @override
  bool get canEdit => group.canEditSetlist;

  @override
  GroupService get lyricGroup => group;

  @override
  List<Song> get extraSongs => group.extraSongs;

  @override
  LyricDoc? editedLyric(Song song, SongVersion version) =>
      group.lyricFor(song.id, song.versions.indexOf(version))?.doc;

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
