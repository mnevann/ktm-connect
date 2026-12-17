import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/group.dart';
import '../services/app_state.dart';
import '../services/group_service.dart';
import '../theme/app_colors.dart';
import '../widgets/ktm_logo.dart';
import 'cell_screen.dart';
import 'eval_screens.dart';
import 'musician_screen.dart';
import 'prayer_screens.dart';

/// Tab "Sel": halaman gabung grup kalau belum gabung, atau grup sel.
/// Daftar lagu sel dan PDF-nya hanya ada di dalam grup.
class SelTab extends StatelessWidget {
  const SelTab({super.key, required this.state, required this.group});

  final AppState state;
  final GroupService group;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: group,
      builder: (context, _) => group.joined
          ? _GroupTab(state: state, group: group)
          : _JoinLanding(group: group),
    );
  }
}

class _JoinLanding extends StatelessWidget {
  const _JoinLanding({required this.group});

  final GroupService group;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return ColoredBox(
      color: AppColors.white,
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(20, top + 14, 12, 24),
            decoration: const BoxDecoration(
              color: AppColors.brown,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Grup Sel',
                        style: TextStyle(
                          fontFamily: AppFonts.serif,
                          fontWeight: FontWeight.w600,
                          fontSize: 30,
                          color: AppColors.white,
                          height: 1.15,
                        ),
                      ),
                    ),
                    KtmLogo(size: 44),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Gabung dengan sel kamu untuk mulai',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.white.withValues(alpha: 0.72),
                  ),
                ),
              ],
            ),
          ),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  20,
                  20,
                  32 + MediaQuery.paddingOf(context).bottom,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _Feature(
                      icon: Icons.queue_music_rounded,
                      text:
                          'Lagu pilihan WL langsung muncul di HP semua '
                          'anggota, lengkap dengan lirik dan PDF',
                    ),
                    const _Feature(
                      icon: Icons.piano_outlined,
                      text:
                          'Pemusik melihat semua lagu dengan chord dalam '
                          'satu halaman',
                    ),
                    const _Feature(
                      icon: Icons.local_florist_outlined,
                      text: 'Doa sel, Rosario, dan Novena',
                    ),
                    const _Feature(
                      icon: Icons.fact_check_outlined,
                      text: 'Evaluasi tugas dari Pelayan Sel',
                    ),
                    const SizedBox(height: 12),
                    JoinForm(group: group),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Feature extends StatelessWidget {
  const _Feature({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: const BoxDecoration(
              color: AppColors.cream,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 20, color: AppColors.goldInk),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(color: AppColors.brown, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}

enum _Section { songs, prayers, members, evaluation }

class _GroupTab extends StatefulWidget {
  const _GroupTab({required this.state, required this.group});

  final AppState state;
  final GroupService group;

  @override
  State<_GroupTab> createState() => _GroupTabState();
}

class _GroupTabState extends State<_GroupTab> {
  _Section _section = _Section.songs;
  late final GroupCellController _controller = GroupCellController(
    widget.group,
  );

  GroupService get group => widget.group;

  String get _rolesText {
    final roles = group.myRoles;
    final rank = group.myRank;
    final tasks = CellRole.values.where(roles.contains).map((r) => r.label);
    final parts = [if (rank != MemberRank.member) rank.label, ...tasks];
    if (parts.isEmpty) return 'Kamu: anggota · pilih tugas di tab Anggota';
    return 'Kamu: ${parts.join(' · ')}';
  }

  void _toast(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.brownDeep,
        content: Text(text),
      ),
    );
  }

  Future<void> _menu(String action) async {
    switch (action) {
      case 'name':
        final name = await askText(
          context,
          title: 'Nama kamu',
          initial: group.savedName,
        );
        if (name != null && name.isNotEmpty) await group.rename(name);
      case 'code':
        await Clipboard.setData(
          ClipboardData(text: group.group?.inviteCode ?? ''),
        );
        _toast('Kode undangan ${group.group?.inviteCode} disalin');
      case 'rank':
        final code = await askText(
          context,
          title: 'Masukkan kode role',
          hint: 'Kode dari Admin',
          caps: TextCapitalization.characters,
          confirm: 'Pakai',
        );
        if (code == null || code.isEmpty) return;
        _toast(await group.claimRank(code));
      case 'stepdown':
        final ok = await confirm(
          context,
          title: 'Berhenti jadi ${group.myRank.label}?',
          body: 'Kamu akan jadi anggota biasa. Untuk kembali, perlu kode role lagi.',
          action: 'Berhenti',
        );
        if (ok) {
          try {
            await group.setRank(group.myUserId!, MemberRank.member);
          } catch (_) {
            _toast('Gagal tersambung ke server. Coba lagi.');
          }
        }
      case 'leave':
        final ok = await confirm(
          context,
          title: 'Keluar dari grup?',
          body: 'Kamu bisa gabung lagi kapan saja dengan kode undangan.',
          action: 'Keluar',
        );
        if (ok) await group.leave();
    }
  }

  @override
  Widget build(BuildContext context) {
    final g = group.group!;
    final segments = Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: SizedBox(
        width: double.infinity,
        child: SegmentedButton<_Section>(
          showSelectedIcon: false,
          style: SegmentedButton.styleFrom(
            selectedBackgroundColor: AppColors.brown,
            selectedForegroundColor: AppColors.white,
            foregroundColor: AppColors.brown,
            side: const BorderSide(color: AppColors.line),
            padding: const EdgeInsets.symmetric(horizontal: 4),
            textStyle: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          segments: const [
            ButtonSegment(value: _Section.songs, label: Text('Lagu')),
            ButtonSegment(value: _Section.prayers, label: Text('Doa')),
            ButtonSegment(value: _Section.members, label: Text('Anggota')),
            ButtonSegment(value: _Section.evaluation, label: Text('Evaluasi')),
          ],
          selected: {_section},
          onSelectionChanged: (s) => setState(() => _section = s.first),
        ),
      ),
    );

    final menu = PopupMenuButton<String>(
      tooltip: 'Menu grup',
      iconColor: AppColors.white,
      color: AppColors.white,
      onSelected: _menu,
      itemBuilder: (_) => [
        const PopupMenuItem(value: 'code', child: Text('Salin kode undangan')),
        const PopupMenuItem(value: 'name', child: Text('Ganti nama saya')),
        if (!group.isAdmin)
          const PopupMenuItem(value: 'rank', child: Text('Masukkan kode role')),
        if (group.isLeader)
          PopupMenuItem(
            value: 'stepdown',
            child: Text('Berhenti jadi ${group.myRank.label}'),
          ),
        const PopupMenuItem(value: 'leave', child: Text('Keluar dari grup')),
      ],
    );

    Widget? body;
    if (_section == _Section.prayers) {
      body = PrayerList(
        state: widget.state,
        highlightSyafaat: group.isIntercessor,
      );
    } else if (_section == _Section.members) {
      body = _MembersView(group: group);
    } else if (_section == _Section.evaluation) {
      body = EvalView(group: group);
    } else if (group.error != null && group.setlist.items.isEmpty) {
      body = RefreshIndicator(
        onRefresh: () => group.reload(),
        child: ListView(
          padding: const EdgeInsets.all(32),
          children: [
            Text(
              group.error!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textMuted),
            ),
          ],
        ),
      );
    }

    return CellTab(
      state: widget.state,
      controller: _controller,
      heading: g.name,
      subtitle: _rolesText,
      trailing: menu,
      banner: segments,
      body: body,
      extraAction: group.isMusician
          ? OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.brown,
                minimumSize: const Size.fromHeight(46),
                side: const BorderSide(color: AppColors.gold, width: 1.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => MusicianScreen(
                    state: widget.state,
                    controller: _controller,
                  ),
                ),
              ),
              icon: const Icon(Icons.piano_outlined),
              label: const Text('Chord Pemusik (semua lagu)'),
            )
          : null,
    );
  }
}

class _CodeCard extends StatelessWidget {
  const _CodeCard({
    required this.label,
    required this.code,
    required this.hint,
    this.actions = const [],
  });

  final String label;
  final String code;
  final String hint;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 10.5,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 2),
                SelectableText(
                  code,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.brown,
                    letterSpacing: 1,
                  ),
                ),
                Text(
                  hint,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          ...actions,
        ],
      ),
    );
  }
}

/// Kode Pelayan Sel: hanya terlihat oleh Admin.
class _LeaderCodeCard extends StatefulWidget {
  const _LeaderCodeCard({required this.group});

  final GroupService group;

  @override
  State<_LeaderCodeCard> createState() => _LeaderCodeCardState();
}

class _LeaderCodeCardState extends State<_LeaderCodeCard> {
  String? _code;
  bool _busy = false;

  Future<void> _run(Future<String?> Function() f) async {
    setState(() => _busy = true);
    try {
      final c = await f();
      if (mounted) setState(() => _code = c);
    } catch (_) {
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final code = _code;
    return _CodeCard(
      label: 'KODE PELAYAN SEL (HANYA ADMIN)',
      code: code ?? '••••••••',
      hint: 'Berikan hanya ke Pelayan Sel. Ganti kalau sudah tersebar.',
      actions: [
        if (_busy)
          const Padding(
            padding: EdgeInsets.all(12),
            child: SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.brown,
              ),
            ),
          )
        else if (code == null)
          IconButton(
            tooltip: 'Lihat kode',
            color: AppColors.brown,
            icon: const Icon(Icons.visibility_outlined),
            onPressed: () => _run(widget.group.leaderCode),
          )
        else ...[
          IconButton(
            tooltip: 'Salin',
            color: AppColors.brown,
            icon: const Icon(Icons.copy_rounded),
            onPressed: () => Clipboard.setData(ClipboardData(text: code)),
          ),
          IconButton(
            tooltip: 'Buat kode baru',
            color: AppColors.brown,
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () async {
              final ok = await confirm(
                context,
                title: 'Buat kode Pelayan Sel baru?',
                body:
                    'Kode lama tidak bisa dipakai lagi. Pelayan Sel yang '
                    'sudah ada tetap jadi Pelayan Sel.',
                action: 'Buat baru',
              );
              if (ok) await _run(widget.group.newLeaderCode);
            },
          ),
        ],
      ],
    );
  }
}

class _MembersView extends StatelessWidget {
  const _MembersView({required this.group});

  final GroupService group;

  Future<void> _memberMenu(
    BuildContext context,
    GroupMember m,
    String action,
  ) async {
    switch (action) {
      case 'leader':
        await group.setRank(m.userId, MemberRank.leader);
      case 'member':
        await group.setRank(m.userId, MemberRank.member);
      case 'kick':
        final ok = await confirm(
          context,
          title: 'Keluarkan ${m.name}?',
          body:
              'Dia tidak bisa melihat grup ini lagi sampai gabung ulang '
              'dengan kode undangan. Riwayat evaluasinya tetap tersimpan.',
          action: 'Keluarkan',
        );
        if (ok) await group.kick(m.userId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final members = group.members;
    return RefreshIndicator(
      color: AppColors.brown,
      onRefresh: () => group.reload(),
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          12,
          16,
          32 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          _CodeCard(
            label: 'KODE UNDANGAN',
            code: group.group?.inviteCode ?? '',
            hint: 'Bagikan hanya ke anggota sel.',
            actions: [
              IconButton(
                tooltip: 'Salin',
                color: AppColors.brown,
                icon: const Icon(Icons.copy_rounded),
                onPressed: () => Clipboard.setData(
                  ClipboardData(text: group.group?.inviteCode ?? ''),
                ),
              ),
            ],
          ),
          if (group.isAdmin) ...[
            const SizedBox(height: 10),
            _LeaderCodeCard(group: group),
          ],
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
            child: Text(
              group.isLeader
                  ? 'Sebagai ${group.myRank.label}, kamu bisa mengatur tugas '
                        'semua anggota dan mengeluarkan anggota.'
                  : 'Pilih tugas untuk dirimu sendiri. Tugas anggota lain '
                        'diatur oleh Pelayan Sel.',
              style: const TextStyle(color: AppColors.textMuted, height: 1.4),
            ),
          ),
          for (final m in members) _memberCard(context, m),
        ],
      ),
    );
  }

  Widget _memberCard(BuildContext context, GroupMember m) {
    final editable = group.canEditRolesOf(m);
    final isMe = m.userId == group.myUserId;
    final menuItems = <PopupMenuEntry<String>>[
      if (group.isAdmin && !isMe && m.rank == MemberRank.member)
        const PopupMenuItem(
          value: 'leader',
          child: Text('Jadikan Pelayan Sel'),
        ),
      if (group.isAdmin && !isMe && m.rank == MemberRank.leader)
        const PopupMenuItem(
          value: 'member',
          child: Text('Jadikan anggota biasa'),
        ),
      if (group.canKick(m))
        const PopupMenuItem(value: 'kick', child: Text('Keluarkan dari grup')),
    ];
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: AppColors.goldLight,
                child: Text(
                  m.name.isEmpty ? '?' : m.name[0].toUpperCase(),
                  style: const TextStyle(
                    color: AppColors.brown,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  isMe ? '${m.name} (kamu)' : m.name,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: AppColors.brown,
                  ),
                ),
              ),
              if (m.rank != MemberRank.member) ...[
                const SizedBox(width: 8),
                RankBadge(rank: m.rank),
              ],
              const Spacer(),
              if (menuItems.isNotEmpty)
                PopupMenuButton<String>(
                  tooltip: 'Atur anggota',
                  color: AppColors.white,
                  iconColor: AppColors.brownSoft,
                  onSelected: (a) => _memberMenu(context, m, a),
                  itemBuilder: (_) => menuItems,
                )
              else
                const SizedBox(height: 40),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final r in CellRole.values)
                FilterChip(
                  label: Text(r.label),
                  selected: m.roles.contains(r),
                  showCheckmark: false,
                  selectedColor: AppColors.brown,
                  disabledColor: AppColors.cream,
                  labelStyle: TextStyle(
                    color: m.roles.contains(r)
                        ? AppColors.white
                        : (editable ? AppColors.brown : AppColors.textMuted),
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: editable
                      ? (on) {
                          final next = {...m.roles};
                          on ? next.add(r) : next.remove(r);
                          group.setRoles(m.userId, next);
                        }
                      : null,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class RankBadge extends StatelessWidget {
  const RankBadge({super.key, required this.rank});

  final MemberRank rank;

  @override
  Widget build(BuildContext context) {
    final admin = rank == MemberRank.admin;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: admin ? AppColors.brownDeep : AppColors.goldLight,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        rank.label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: admin ? AppColors.white : AppColors.goldInk,
        ),
      ),
    );
  }
}

/// Form gabung grup: isi nama dan kode undangan.
class JoinForm extends StatefulWidget {
  const JoinForm({super.key, required this.group});

  final GroupService group;

  @override
  State<JoinForm> createState() => _JoinFormState();
}

class _JoinFormState extends State<JoinForm> {
  late final _name = TextEditingController(text: widget.group.savedName);
  final _code = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _join() async {
    if (_name.text.trim().isEmpty || _code.text.trim().isEmpty) {
      setState(() => _error = 'Isi nama dan kode undangan dulu.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final err = await widget.group.join(_code.text, _name.text);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = err;
    });
  }

  @override
  Widget build(BuildContext context) {
    InputDecoration deco(String label, String hint, IconData icon) =>
        InputDecoration(
          labelText: label,
          hintText: hint,
          prefixIcon: Icon(icon, color: AppColors.brownSoft),
          filled: true,
          fillColor: AppColors.cream,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Minta kode undangan ke Pelayan Sel kamu. Tidak perlu email atau '
          'password.',
          style: TextStyle(color: AppColors.textMuted, height: 1.4),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _name,
          textCapitalization: TextCapitalization.words,
          cursorColor: AppColors.brown,
          decoration: deco(
            'Nama kamu',
            'mis. Evan',
            Icons.person_outline_rounded,
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _code,
          textCapitalization: TextCapitalization.characters,
          cursorColor: AppColors.brown,
          decoration: deco(
            'Kode undangan',
            'mis. THERESIA-1234',
            Icons.key_outlined,
          ),
          onSubmitted: (_) => _join(),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!, style: const TextStyle(color: Color(0xFFB3261E))),
        ],
        const SizedBox(height: 20),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.brown,
            foregroundColor: AppColors.white,
            minimumSize: const Size.fromHeight(50),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          onPressed: _busy ? null : _join,
          child: _busy
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.white,
                  ),
                )
              : const Text('Gabung grup'),
        ),
        if (!widget.group.configured) ...[
          const SizedBox(height: 16),
          const Text(
            'Server grup belum disiapkan di versi ini.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textMuted),
          ),
        ],
      ],
    );
  }
}

Future<String?> askText(
  BuildContext context, {
  required String title,
  String initial = '',
  String? hint,
  TextCapitalization caps = TextCapitalization.words,
  String confirm = 'Simpan',
}) {
  final c = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: AppColors.white,
      title: Text(title),
      content: TextField(
        controller: c,
        autofocus: true,
        textCapitalization: caps,
        decoration: InputDecoration(hintText: hint),
        onSubmitted: (v) => Navigator.pop(context, v.trim()),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, c.text.trim()),
          child: Text(confirm),
        ),
      ],
    ),
  );
}

Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String body,
  required String action,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: AppColors.white,
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(action),
        ),
      ],
    ),
  );
  return ok == true;
}
