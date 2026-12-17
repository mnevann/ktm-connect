import 'package:flutter/material.dart';

import '../models/group.dart';
import '../services/group_service.dart';
import '../theme/app_colors.dart';
import 'group_screen.dart' show confirm;

/// Bagian "Evaluasi" di grup sel: daftar nama anggota. Semua anggota bisa
/// melihat, hanya Pelayan Sel dan Admin yang bisa menulis.
class EvalView extends StatelessWidget {
  const EvalView({super.key, required this.group});

  final GroupService group;

  @override
  Widget build(BuildContext context) {
    final people = [...group.evalPeople]
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return RefreshIndicator(
      color: AppColors.brown,
      onRefresh: () => group.reload(),
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          14,
          16,
          32 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
            child: Text(
              group.isLeader
                  ? 'Ketuk nama untuk menulis evaluasi per tugas. Setiap catatan '
                        'punya tanggal tugasnya sendiri.'
                  : 'Evaluasi ditulis oleh Pelayan Sel. Ketuk nama untuk '
                        'melihat catatan per tugas.',
              style: const TextStyle(color: AppColors.textMuted, height: 1.4),
            ),
          ),
          if (people.isEmpty)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Text(
                'Belum ada nama. Nama anggota otomatis masuk ke sini saat '
                'mereka gabung grup.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textMuted),
              ),
            ),
          for (final p in people) _PersonCard(group: group, person: p),
        ],
      ),
    );
  }
}

class _PersonCard extends StatelessWidget {
  const _PersonCard({required this.group, required this.person});

  final GroupService group;
  final EvalPerson person;

  @override
  Widget build(BuildContext context) {
    final entries = group.entriesFor(person.id);
    final active = group.isStillMember(person);
    final last = entries.isEmpty ? null : entries.first.date;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) =>
                  EvalPersonScreen(group: group, personId: person.id),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: active
                      ? AppColors.goldLight
                      : AppColors.line,
                  child: Text(
                    person.name.isEmpty ? '?' : person.name[0].toUpperCase(),
                    style: const TextStyle(
                      color: AppColors.brown,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        active ? person.name : '${person.name} (sudah keluar)',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: active ? AppColors.brown : AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          for (final r in CellRole.values)
                            _CountPill(
                              label: r.short,
                              count: entries.where((e) => e.task == r).length,
                            ),
                        ],
                      ),
                      if (last != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Terakhir: ${formatDateShort(last)}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (group.isLeader)
                  PopupMenuButton<String>(
                    tooltip: 'Atur nama',
                    color: AppColors.white,
                    iconColor: AppColors.brownSoft,
                    onSelected: (_) async {
                      final ok = await confirm(
                        context,
                        title: 'Hapus ${person.name} dari evaluasi?',
                        body: entries.isEmpty
                            ? 'Nama ini akan dihapus dari daftar evaluasi.'
                            : 'Nama ini dan ${entries.length} catatan '
                                  'evaluasinya akan dihapus permanen.',
                        action: 'Hapus',
                      );
                      if (ok) await group.deleteEvalPerson(person.id);
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'delete',
                        child: Text('Hapus dari evaluasi'),
                      ),
                    ],
                  )
                else
                  const Padding(
                    padding: EdgeInsets.only(right: 8),
                    child: Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.brownSoft,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CountPill extends StatelessWidget {
  const _CountPill({required this.label, required this.count});

  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    final has = count > 0;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: has ? AppColors.cream : AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: has ? AppColors.goldLight : AppColors.line),
      ),
      child: Text(
        '$label $count',
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: has ? AppColors.goldInk : AppColors.textMuted,
        ),
      ),
    );
  }
}

/// Halaman evaluasi satu orang, dipisah per tugas. Setiap catatan tampil
/// sebagai kartu sendiri dengan tanggal tugasnya.
class EvalPersonScreen extends StatelessWidget {
  const EvalPersonScreen({
    super.key,
    required this.group,
    required this.personId,
  });

  final GroupService group;
  final String personId;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: group,
      builder: (context, _) {
        EvalPerson? person;
        for (final p in group.evalPeople) {
          if (p.id == personId) person = p;
        }
        if (person == null || !group.joined) {
          return Scaffold(
            appBar: AppBar(
              backgroundColor: AppColors.brown,
              foregroundColor: AppColors.white,
            ),
            body: const Center(
              child: Text(
                'Nama ini sudah dihapus dari evaluasi.',
                style: TextStyle(color: AppColors.textMuted),
              ),
            ),
          );
        }
        final p = person;
        return DefaultTabController(
          length: CellRole.values.length,
          child: Builder(
            builder: (context) => Scaffold(
              backgroundColor: AppColors.white,
              appBar: AppBar(
                backgroundColor: AppColors.brown,
                foregroundColor: AppColors.white,
                title: Text(
                  p.name,
                  style: const TextStyle(
                    fontFamily: AppFonts.serif,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                bottom: TabBar(
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  labelColor: AppColors.white,
                  unselectedLabelColor: AppColors.white.withValues(alpha: 0.6),
                  indicatorColor: AppColors.gold,
                  indicatorWeight: 3,
                  dividerColor: Colors.transparent,
                  labelStyle: const TextStyle(fontWeight: FontWeight.w700),
                  tabs: [
                    for (final r in CellRole.values)
                      Tab(
                        text:
                            '${r.label} (${group.entriesFor(p.id, r).length})',
                      ),
                  ],
                ),
              ),
              floatingActionButton: group.isLeader
                  ? FloatingActionButton.extended(
                      backgroundColor: AppColors.brown,
                      foregroundColor: AppColors.white,
                      icon: const Icon(Icons.edit_note_rounded),
                      label: const Text('Tulis evaluasi'),
                      onPressed: () => showEvalEditor(
                        context,
                        group: group,
                        person: p,
                        task:
                            CellRole.values[DefaultTabController.of(context)
                                .index],
                      ),
                    )
                  : null,
              body: TabBarView(
                children: [
                  for (final r in CellRole.values)
                    _EntryList(group: group, person: p, task: r),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _EntryList extends StatelessWidget {
  const _EntryList({
    required this.group,
    required this.person,
    required this.task,
  });

  final GroupService group;
  final EvalPerson person;
  final CellRole task;

  @override
  Widget build(BuildContext context) {
    final entries = group.entriesFor(person.id, task);
    if (entries.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(40),
        children: [
          const Icon(
            Icons.event_note_outlined,
            size: 44,
            color: AppColors.goldLight,
          ),
          const SizedBox(height: 12),
          Text(
            'Belum ada evaluasi ${task.label} untuk ${person.name}.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textMuted, height: 1.4),
          ),
        ],
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      itemCount: entries.length,
      itemBuilder: (context, i) =>
          _EntryCard(group: group, person: person, entry: entries[i]),
    );
  }
}

class _EntryCard extends StatelessWidget {
  const _EntryCard({
    required this.group,
    required this.person,
    required this.entry,
  });

  final GroupService group;
  final EvalPerson person;
  final EvalEntry entry;

  @override
  Widget build(BuildContext context) {
    final by = entry.updatedBy;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
        boxShadow: [
          BoxShadow(
            color: AppColors.brown.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(14, 8, 4, 8),
            decoration: const BoxDecoration(
              color: AppColors.cream,
              borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.calendar_today_rounded,
                  size: 16,
                  color: AppColors.goldInk,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    formatDateLong(entry.date),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.brown,
                    ),
                  ),
                ),
                if (group.isLeader) ...[
                  IconButton(
                    tooltip: 'Edit',
                    visualDensity: VisualDensity.compact,
                    color: AppColors.brownSoft,
                    icon: const Icon(Icons.edit_outlined, size: 20),
                    onPressed: () => showEvalEditor(
                      context,
                      group: group,
                      person: person,
                      task: entry.task,
                      entry: entry,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Hapus',
                    visualDensity: VisualDensity.compact,
                    color: AppColors.brownSoft,
                    icon: const Icon(Icons.delete_outline_rounded, size: 20),
                    onPressed: () async {
                      final ok = await confirm(
                        context,
                        title: 'Hapus catatan ini?',
                        body:
                            'Evaluasi ${entry.task.label} tanggal '
                            '${formatDateShort(entry.date)} akan dihapus.',
                        action: 'Hapus',
                      );
                      if (ok) await group.deleteEval(entry.id);
                    },
                  ),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: SelectableText(
              entry.note.isEmpty ? '(tanpa catatan)' : entry.note,
              style: const TextStyle(
                fontSize: 15,
                height: 1.5,
                color: AppColors.brownDeep,
              ),
            ),
          ),
          if (by != null && by.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 12),
              child: Text(
                'oleh $by'
                '${entry.updatedAt == null ? '' : ' · ${formatDateShort(entry.updatedAt!)}'}',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textMuted,
                ),
              ),
            )
          else
            const SizedBox(height: 12),
        ],
      ),
    );
  }
}

/// Lembar untuk menulis atau mengedit satu catatan evaluasi.
Future<void> showEvalEditor(
  BuildContext context, {
  required GroupService group,
  required EvalPerson person,
  required CellRole task,
  EvalEntry? entry,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.white,
    showDragHandle: true,
    builder: (_) =>
        _EvalEditor(group: group, person: person, task: task, entry: entry),
  );
}

class _EvalEditor extends StatefulWidget {
  const _EvalEditor({
    required this.group,
    required this.person,
    required this.task,
    this.entry,
  });

  final GroupService group;
  final EvalPerson person;
  final CellRole task;
  final EvalEntry? entry;

  @override
  State<_EvalEditor> createState() => _EvalEditorState();
}

class _EvalEditorState extends State<_EvalEditor> {
  late CellRole _task = widget.task;
  late DateTime _date = widget.entry?.date ?? DateTime.now();
  late final _note = TextEditingController(text: widget.entry?.note ?? '');
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 366)),
      helpText: 'Tanggal tugas',
      cancelText: 'Batal',
      confirmText: 'Pilih',
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: Theme.of(context).colorScheme.copyWith(
            primary: AppColors.brown,
            onPrimary: AppColors.white,
            surface: AppColors.white,
            surfaceTint: Colors.transparent,
          ),
          datePickerTheme: const DatePickerThemeData(
            backgroundColor: AppColors.white,
            headerBackgroundColor: AppColors.brown,
            headerForegroundColor: AppColors.white,
          ),
        ),
        child: child!,
      ),
    );
    if (d != null) setState(() => _date = d);
  }

  Future<void> _save() async {
    if (_note.text.trim().isEmpty) {
      setState(() => _error = 'Tulis catatan evaluasinya dulu.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.group.saveEval(
        id: widget.entry?.id,
        personId: widget.person.id,
        task: _task,
        date: _date,
        note: _note.text,
      );
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'Gagal menyimpan. Cek internet lalu coba lagi.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.entry != null;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${editing ? 'Edit' : 'Tulis'} evaluasi · ${widget.person.name}',
              style: const TextStyle(
                fontFamily: AppFonts.serif,
                fontWeight: FontWeight.w600,
                fontSize: 20,
                color: AppColors.brown,
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Tugas',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.textMuted,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final r in CellRole.values)
                  ChoiceChip(
                    label: Text(r.label),
                    selected: _task == r,
                    showCheckmark: false,
                    selectedColor: AppColors.brown,
                    labelStyle: TextStyle(
                      color: _task == r ? AppColors.white : AppColors.brown,
                      fontWeight: FontWeight.w600,
                    ),
                    onSelected: (_) => setState(() => _task = r),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Material(
              color: AppColors.cream,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: _pickDate,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.calendar_today_rounded,
                        size: 18,
                        color: AppColors.goldInk,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          formatDateLong(_date),
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: AppColors.brown,
                          ),
                        ),
                      ),
                      const Text(
                        'Ganti',
                        style: TextStyle(
                          color: AppColors.goldInk,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _note,
              minLines: 4,
              maxLines: 10,
              textCapitalization: TextCapitalization.sentences,
              cursorColor: AppColors.brown,
              decoration: InputDecoration(
                hintText: 'Catatan evaluasi untuk tugas ini',
                filled: true,
                fillColor: AppColors.cream,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: const TextStyle(color: Color(0xFFB3261E))),
            ],
            const SizedBox(height: 16),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.brown,
                foregroundColor: AppColors.white,
                minimumSize: const Size.fromHeight(50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: _busy ? null : _save,
              child: _busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.white,
                      ),
                    )
                  : Text(editing ? 'Simpan perubahan' : 'Simpan evaluasi'),
            ),
          ],
        ),
      ),
    );
  }
}
