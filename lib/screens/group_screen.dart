import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/group.dart';
import '../services/app_state.dart';
import '../services/group_service.dart';
import '../theme/app_colors.dart';
import 'cell_screen.dart';
import 'musician_screen.dart';
import 'prayer_screens.dart';

/// Tab "Sel": daftar pribadi kalau belum gabung grup, atau grup sel bersama.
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
          : CellTab(
              state: state,
              banner: _JoinBanner(state: state, group: group),
            ),
    );
  }
}

class _JoinBanner extends StatelessWidget {
  const _JoinBanner({required this.state, required this.group});

  final AppState state;
  final GroupService group;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
        decoration: BoxDecoration(
          color: AppColors.cream,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.goldLight),
        ),
        child: Row(
          children: [
            const Icon(Icons.groups_rounded, color: AppColors.gold),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Tersambung dengan WL, pemusik, dan anggota grup sel',
                style: TextStyle(
                  color: AppColors.brown,
                  fontWeight: FontWeight.w600,
                  height: 1.3,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.brown,
                    foregroundColor: AppColors.white,
                    visualDensity: VisualDensity.compact,
                  ),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => JoinGroupScreen(group: group),
                    ),
                  ),
                  child: const Text('Gabung grup'),
                ),
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.brown,
                    visualDensity: VisualDensity.compact,
                  ),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => Scaffold(
                        backgroundColor: AppColors.white,
                        appBar: AppBar(
                          backgroundColor: AppColors.brown,
                          foregroundColor: AppColors.white,
                          title: const Text('Doa Sel'),
                        ),
                        body: PrayerList(state: state),
                      ),
                    ),
                  ),
                  child: const Text('Lihat doa'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

enum _Section { songs, prayers, members }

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
    if (roles.isEmpty) return 'Kamu: anggota · pilih role di tab Anggota';
    return 'Kamu: ${CellRole.values.where(roles.contains).map((r) => r.label).join(' · ')}';
  }

  Future<void> _menu(String action) async {
    switch (action) {
      case 'name':
        final name = await _askText(
          context,
          title: 'Nama kamu',
          initial: group.savedName,
        );
        if (name != null) await group.rename(name);
      case 'code':
        await Clipboard.setData(
          ClipboardData(text: group.group?.inviteCode ?? ''),
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              backgroundColor: AppColors.brownDeep,
              content: Text('Kode undangan ${group.group?.inviteCode} disalin'),
            ),
          );
        }
      case 'leave':
        final ok = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: AppColors.white,
            title: const Text('Keluar dari grup?'),
            content: const Text(
              'Kamu bisa gabung lagi kapan saja dengan kode undangan.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Batal'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Keluar'),
              ),
            ],
          ),
        );
        if (ok == true) await group.leave();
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
          ),
          segments: const [
            ButtonSegment(
              value: _Section.songs,
              label: Text('Lagu'),
              icon: Icon(Icons.queue_music_rounded),
            ),
            ButtonSegment(
              value: _Section.prayers,
              label: Text('Doa'),
              icon: Icon(Icons.local_florist_outlined),
            ),
            ButtonSegment(
              value: _Section.members,
              label: Text('Anggota'),
              icon: Icon(Icons.people_outline_rounded),
            ),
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
      itemBuilder: (_) => const [
        PopupMenuItem(value: 'code', child: Text('Salin kode undangan')),
        PopupMenuItem(value: 'name', child: Text('Ganti nama saya')),
        PopupMenuItem(value: 'leave', child: Text('Keluar dari grup')),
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

class _MembersView extends StatelessWidget {
  const _MembersView({required this.group});

  final GroupService group;

  @override
  Widget build(BuildContext context) {
    final members = group.members;
    return RefreshIndicator(
      color: AppColors.brown,
      onRefresh: () => group.reload(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          Container(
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
                      const Text(
                        'KODE UNDANGAN',
                        style: TextStyle(
                          fontSize: 10.5,
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      SelectableText(
                        group.group?.inviteCode ?? '',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.brown,
                          letterSpacing: 1,
                        ),
                      ),
                      const Text(
                        'Bagikan hanya ke anggota sel.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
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
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(4, 18, 4, 8),
            child: Text(
              'Ketuk role untuk mengganti tugas. WL bisa memilih lagu, '
              'Pemusik melihat chord, Doa Syafaat mendapat template doa.',
              style: TextStyle(color: AppColors.textMuted, height: 1.4),
            ),
          ),
          for (final m in members)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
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
                      Expanded(
                        child: Text(
                          m.userId == group.myUserId
                              ? '${m.name} (kamu)'
                              : m.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                            color: AppColors.brown,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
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
                          labelStyle: TextStyle(
                            color: m.roles.contains(r)
                                ? AppColors.white
                                : AppColors.brown,
                            fontWeight: FontWeight.w600,
                          ),
                          onSelected: (on) {
                            final next = {...m.roles};
                            on ? next.add(r) : next.remove(r);
                            group.setRoles(m.userId, next);
                          },
                        ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Halaman gabung grup: isi nama dan kode undangan.
class JoinGroupScreen extends StatefulWidget {
  const JoinGroupScreen({super.key, required this.group});

  final GroupService group;

  @override
  State<JoinGroupScreen> createState() => _JoinGroupScreenState();
}

class _JoinGroupScreenState extends State<JoinGroupScreen> {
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
    if (err == null) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _busy = false;
        _error = err;
      });
    }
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

    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        backgroundColor: AppColors.brown,
        foregroundColor: AppColors.white,
        title: const Text(
          'Gabung Grup Sel',
          style: TextStyle(
            fontFamily: AppFonts.serif,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const Text(
                'Minta kode undangan ke admin sel kamu. Tidak perlu email '
                'atau password.',
                style: TextStyle(color: AppColors.textMuted, height: 1.4),
              ),
              const SizedBox(height: 20),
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
                    : const Text('Gabung'),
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
          ),
        ),
      ),
    );
  }
}

Future<String?> _askText(
  BuildContext context, {
  required String title,
  String initial = '',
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
        textCapitalization: TextCapitalization.words,
        onSubmitted: (v) => Navigator.pop(context, v.trim()),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, c.text.trim()),
          child: const Text('Simpan'),
        ),
      ],
    ),
  );
}
