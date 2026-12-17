import 'package:flutter/material.dart';

import '../data/song_repository.dart';
import '../models/cell_controller.dart';
import '../models/cell_list.dart';
import '../models/song.dart';
import '../services/app_state.dart';
import '../services/cell_pdf_export.dart';
import '../services/group_service.dart';
import '../theme/app_colors.dart';
import '../widgets/ktm_logo.dart';
import 'cell_lyrics_screen.dart';
import 'lyric_editor_screen.dart';
import 'song_screen.dart';

/// Tab "Sel": menyusun daftar lagu untuk kegiatan sel.
class CellTab extends StatefulWidget {
  const CellTab({
    super.key,
    required this.state,
    this.controller,
    this.heading = 'Lagu Sel',
    this.subtitle,
    this.trailing,
    this.banner,
    this.extraAction,
    this.body,
  });

  final AppState state;

  /// Sumber daftar lagu. Kosong = daftar pribadi di HP ini.
  final CellListController? controller;

  /// Judul besar di header dan teks kecil di bawahnya.
  final String heading;
  final String? subtitle;

  /// Tombol tambahan di pojok header (mis. menu grup).
  final Widget? trailing;

  /// Kartu di bawah header (mis. ajakan gabung grup).
  final Widget? banner;

  /// Tombol tambahan di bawah "Lihat lirik" (mis. halaman Pemusik).
  final Widget? extraAction;

  /// Kalau diisi, menggantikan daftar lagu (mis. tab Doa / Anggota di grup).
  final Widget? body;

  @override
  State<CellTab> createState() => _CellTabState();
}

class _CellTabState extends State<CellTab> {
  bool _exporting = false;

  AppState get state => widget.state;
  late CellListController _local = LocalCellController(widget.state);
  CellListController get c => widget.controller ?? _local;

  @override
  void didUpdateWidget(CellTab old) {
    super.didUpdateWidget(old);
    if (old.state != widget.state) _local = LocalCellController(widget.state);
  }

  Future<void> _editTitle() async {
    final controller = TextEditingController(text: c.title);
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.white,
        title: const Text(
          'Judul daftar lagu',
          style: TextStyle(
            fontFamily: AppFonts.serif,
            fontWeight: FontWeight.w600,
            color: AppColors.brown,
          ),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.characters,
          cursorColor: AppColors.brown,
          decoration: const InputDecoration(
            hintText: 'mis. LAGU SEL (08-10-26)',
            helperText: 'Dipakai sebagai judul di lirik dan PDF',
          ),
          onSubmitted: (v) => Navigator.pop(context, v),
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(context, defaultCellTitle(DateTime.now())),
            child: const Text('Tanggal hari ini'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    if (result != null && result.trim().isNotEmpty) {
      await c.setTitle(result.trim());
    }
  }

  Future<void> _addSongs() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _SongPicker(state: state, controller: c),
    );
  }

  Future<void> _confirmClear() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.white,
        title: const Text('Kosongkan daftar?'),
        content: const Text('Semua lagu di daftar sel akan dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Kosongkan'),
          ),
        ],
      ),
    );
    if (ok == true) await c.clear();
  }

  Future<void> _downloadPdf() async {
    setState(() => _exporting = true);
    try {
      await downloadCellPdf(context, c);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('PDF gagal dibuat: $e')));
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  void _openLyrics() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CellLyricsScreen(state: state, controller: c),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) => _build(context),
    );
  }

  Widget _build(BuildContext context) {
    final songs = c.songs;
    final hasSongs = songs.isNotEmpty;
    final canEdit = c.canEdit;
    if (widget.body != null) {
      return Column(
        children: [
          _CellHeader(
            heading: widget.heading,
            subtitle: widget.subtitle,
            trailing: widget.trailing,
            canEdit: false,
            title: null,
            count: songs.length,
            onEditTitle: _editTitle,
            onClear: null,
          ),
          ?widget.banner,
          Expanded(child: widget.body!),
        ],
      );
    }
    return Column(
      children: [
        _CellHeader(
          heading: widget.heading,
          subtitle: widget.subtitle,
          trailing: widget.trailing,
          canEdit: canEdit,
          title: c.title,
          count: songs.length,
          onEditTitle: _editTitle,
          onClear: hasSongs && canEdit ? _confirmClear : null,
        ),
        ?widget.banner,
        if (hasSongs)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
            child: Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.brown,
                      foregroundColor: AppColors.white,
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: _openLyrics,
                    icon: const Icon(Icons.chrome_reader_mode_outlined),
                    label: const Text('Lihat lirik'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.brown,
                      minimumSize: const Size.fromHeight(48),
                      side: const BorderSide(color: AppColors.gold, width: 1.5),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: _exporting ? null : _downloadPdf,
                    icon: _exporting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.brown,
                            ),
                          )
                        : const Icon(Icons.picture_as_pdf_outlined),
                    label: const Text('Download PDF'),
                  ),
                ),
              ],
            ),
          ),
        if (hasSongs && widget.extraAction != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
            child: widget.extraAction,
          ),
        Expanded(
          child: hasSongs && !canEdit
              ? ListView.builder(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    10,
                    16,
                    24 + MediaQuery.paddingOf(context).bottom,
                  ),
                  itemCount: songs.length,
                  itemBuilder: (context, i) {
                    final (song, version) = songs[i];
                    return _CellSongTile(
                      index: i,
                      song: song,
                      version: version,
                      onOpen: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => SongScreen(song: song, state: state),
                        ),
                      ),
                    );
                  },
                )
              : hasSongs
              ? ReorderableListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 96),
                  buildDefaultDragHandles: false,
                  itemCount: songs.length,
                  onReorderItem: c.move,
                  proxyDecorator: (child, _, _) =>
                      Material(color: Colors.transparent, child: child),
                  itemBuilder: (context, i) {
                    final (song, version) = songs[i];
                    return _CellSongTile(
                      key: ValueKey(song.id),
                      index: i,
                      song: song,
                      version: version,
                      onOpen: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => SongScreen(song: song, state: state),
                        ),
                      ),
                      onRemove: () => c.remove(song.id),
                    );
                  },
                )
              : _CellEmpty(canEdit: canEdit),
        ),
        if (canEdit)
          Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              0,
              16,
              12 + MediaQuery.paddingOf(context).bottom,
            ),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.gold,
                  foregroundColor: AppColors.brownDeep,
                  minimumSize: const Size.fromHeight(50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  textStyle: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                onPressed: _addSongs,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Pilih lagu'),
              ),
            ),
          ),
      ],
    );
  }
}

class _CellHeader extends StatelessWidget {
  const _CellHeader({
    required this.heading,
    required this.subtitle,
    required this.trailing,
    required this.canEdit,
    required this.title,
    required this.count,
    required this.onEditTitle,
    required this.onClear,
  });

  final String heading;
  final String? subtitle;
  final Widget? trailing;
  final bool canEdit;

  /// Kosong = kartu judul daftar tidak ditampilkan.
  final String? title;
  final int count;
  final VoidCallback onEditTitle;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(20, top + 14, 12, 20),
      decoration: const BoxDecoration(
        color: AppColors.brown,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  heading,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: AppFonts.serif,
                    fontWeight: FontWeight.w600,
                    fontSize: 30,
                    color: AppColors.white,
                    height: 1.15,
                  ),
                ),
              ),
              if (onClear != null)
                IconButton(
                  tooltip: 'Kosongkan daftar',
                  color: AppColors.white,
                  icon: const Icon(Icons.delete_sweep_outlined),
                  onPressed: onClear,
                ),
              trailing ?? const KtmLogo(size: 44),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            subtitle ??
                (count == 0
                    ? 'Susun lagu untuk kegiatan sel'
                    : '$count lagu · seret untuk mengubah urutan'),
            style: TextStyle(
              fontSize: 13,
              color: AppColors.white.withValues(alpha: 0.72),
            ),
          ),
          if (title != null) ...[
            const SizedBox(height: 16),
            Material(
              color: AppColors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: canEdit ? onEditTitle : null,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'JUDUL',
                              style: TextStyle(
                                fontSize: 10.5,
                                letterSpacing: 1.2,
                                fontWeight: FontWeight.w700,
                                color: AppColors.white.withValues(alpha: 0.6),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              title!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppColors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (canEdit)
                        const Icon(
                          Icons.edit_outlined,
                          color: AppColors.goldLight,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CellSongTile extends StatelessWidget {
  const _CellSongTile({
    super.key,
    required this.index,
    required this.song,
    required this.version,
    required this.onOpen,
    this.onRemove,
  });

  final int index;
  final Song song;
  final SongVersion version;
  final VoidCallback onOpen;

  /// Kosong = hanya bisa dilihat (bukan WL).
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onOpen,
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.line),
            ),
            padding: EdgeInsets.fromLTRB(onRemove == null ? 14 : 4, 8, 4, 8),
            child: Row(
              children: [
                if (onRemove != null)
                  ReorderableDragStartListener(
                    index: index,
                    child: const Padding(
                      padding: EdgeInsets.all(8),
                      child: Icon(
                        Icons.drag_indicator_rounded,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                Container(
                  width: 34,
                  height: 34,
                  decoration: const BoxDecoration(
                    color: AppColors.cream,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '${index + 1}',
                    style: const TextStyle(
                      fontFamily: AppFonts.serif,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: AppColors.brown,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        song.displayTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: AppColors.brown,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        [
                          song.category,
                          if (song.versions.length > 1) version.label,
                        ].join('  ·  '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                if (onRemove != null)
                  IconButton(
                    tooltip: 'Hapus dari daftar',
                    icon: const Icon(Icons.close_rounded),
                    color: AppColors.textMuted,
                    onPressed: onRemove,
                  )
                else
                  const Padding(
                    padding: EdgeInsets.all(8),
                    child: Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.textMuted,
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

class _CellEmpty extends StatelessWidget {
  const _CellEmpty({required this.canEdit});

  final bool canEdit;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: AppColors.cream,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.queue_music_rounded,
                size: 32,
                color: AppColors.gold,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Belum ada lagu',
              style: TextStyle(
                fontFamily: AppFonts.serif,
                fontWeight: FontWeight.w600,
                fontSize: 20,
                color: AppColors.brown,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              canEdit
                  ? 'Pilih lagu untuk kegiatan sel. Daftarnya bisa dibuka sebagai '
                        'lirik tanpa chord atau diunduh sebagai PDF.'
                  : 'Lagu yang dipilih WL akan muncul di sini secara otomatis.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textMuted, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}

/// Lembar bawah untuk mencari dan mencentang lagu.
class _SongPicker extends StatefulWidget {
  const _SongPicker({required this.state, required this.controller});

  final AppState state;
  final CellListController controller;

  @override
  State<_SongPicker> createState() => _SongPickerState();
}

class _SongPickerState extends State<_SongPicker> {
  String _query = '';

  void _openEditor(BuildContext context, GroupService group, [Song? song]) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => LyricEditorScreen(group: group, song: song),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final height = MediaQuery.sizeOf(context).height * 0.85;
    final inset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: inset),
      child: SizedBox(
        height: height - inset * 0.5,
        child: ListenableBuilder(
          listenable: widget.controller,
          builder: (context, _) {
            final results = SongRepository.search([
              ...widget.controller.extraSongs,
              ...state.songs,
            ], _query);
            final group = widget.controller.lyricGroup;
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Pilih lagu',
                          style: TextStyle(
                            fontFamily: AppFonts.serif,
                            fontWeight: FontWeight.w600,
                            fontSize: 22,
                            color: AppColors.brown,
                          ),
                        ),
                      ),
                      Text(
                        '${widget.controller.itemCount} dipilih',
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.brown,
                          foregroundColor: AppColors.white,
                        ),
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Selesai'),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(
                    onChanged: (v) => setState(() => _query = v),
                    cursorColor: AppColors.brown,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: AppColors.cream,
                      hintText: 'Cari judul atau potongan lirik',
                      hintStyle: const TextStyle(color: AppColors.textMuted),
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: AppColors.brownSoft,
                      ),
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                if (group != null && group.canEditSetlist)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.brown,
                        ),
                        onPressed: () => _openEditor(context, group),
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('Lagu baru di luar buku'),
                      ),
                    ),
                  ),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
                    itemCount: results.length,
                    itemBuilder: (context, i) {
                      final song = results[i];
                      final picked = widget.controller.contains(song.id);
                      return CheckboxListTile(
                        value: picked,
                        secondary: song.extra && group != null
                            ? IconButton(
                                tooltip: 'Edit lagu tambahan',
                                color: AppColors.brownSoft,
                                icon: const Icon(Icons.edit_outlined),
                                onPressed: () =>
                                    _openEditor(context, group, song),
                              )
                            : null,
                        activeColor: AppColors.brown,
                        controlAffinity: ListTileControlAffinity.trailing,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        title: Text(
                          song.displayTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: AppColors.brown,
                          ),
                        ),
                        subtitle: Text(
                          song.category,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textMuted,
                          ),
                        ),
                        onChanged: (_) => widget.controller.toggle(song.id),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
