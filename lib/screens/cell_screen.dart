import 'package:flutter/material.dart';

import '../data/song_repository.dart';
import '../models/cell_list.dart';
import '../models/song.dart';
import '../services/app_state.dart';
import '../services/cell_pdf_export.dart';
import '../theme/app_colors.dart';
import '../widgets/ktm_logo.dart';
import 'cell_lyrics_screen.dart';
import 'song_screen.dart';

/// Tab "Sel": menyusun daftar lagu untuk kegiatan sel.
class CellTab extends StatefulWidget {
  const CellTab({super.key, required this.state});

  final AppState state;

  @override
  State<CellTab> createState() => _CellTabState();
}

class _CellTabState extends State<CellTab> {
  bool _exporting = false;

  AppState get state => widget.state;

  Future<void> _editTitle() async {
    final controller = TextEditingController(text: state.cell.title);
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
      await state.setCellTitle(result.trim());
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
      builder: (_) => _SongPicker(state: state),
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
    if (ok == true) await state.clearCell();
  }

  Future<void> _downloadPdf() async {
    setState(() => _exporting = true);
    try {
      await downloadCellPdf(context, state);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('PDF gagal dibuat: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  void _openLyrics() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CellLyricsScreen(state: state),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final songs = state.cellSongs;
    final hasSongs = songs.isNotEmpty;
    return Column(
      children: [
        _CellHeader(
          title: state.cell.title,
          count: songs.length,
          onEditTitle: _editTitle,
          onClear: hasSongs ? _confirmClear : null,
        ),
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
        Expanded(
          child: hasSongs
              ? ReorderableListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 96),
                  buildDefaultDragHandles: false,
                  itemCount: songs.length,
                  onReorderItem: state.moveCellItem,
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
                      onRemove: () => state.removeFromCell(song.id),
                    );
                  },
                )
              : const _CellEmpty(),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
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
    required this.title,
    required this.count,
    required this.onEditTitle,
    required this.onClear,
  });

  final String title;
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
              const Expanded(
                child: Text(
                  'Lagu Sel',
                  style: TextStyle(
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
              const KtmLogo(size: 44),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            count == 0
                ? 'Susun lagu untuk kegiatan sel'
                : '$count lagu · seret untuk mengubah urutan',
            style: TextStyle(
              fontSize: 13,
              color: AppColors.white.withValues(alpha: 0.72),
            ),
          ),
          const SizedBox(height: 16),
          Material(
            color: AppColors.white.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: onEditTitle,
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
                            title,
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
                    const Icon(Icons.edit_outlined, color: AppColors.goldLight),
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

class _CellSongTile extends StatelessWidget {
  const _CellSongTile({
    super.key,
    required this.index,
    required this.song,
    required this.version,
    required this.onOpen,
    required this.onRemove,
  });

  final int index;
  final Song song;
  final SongVersion version;
  final VoidCallback onOpen;
  final VoidCallback onRemove;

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
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
            child: Row(
              children: [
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
                IconButton(
                  tooltip: 'Hapus dari daftar',
                  icon: const Icon(Icons.close_rounded),
                  color: AppColors.textMuted,
                  onPressed: onRemove,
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
  const _CellEmpty();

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
            const Text(
              'Pilih lagu untuk kegiatan sel. Daftarnya bisa dibuka sebagai '
              'lirik tanpa chord atau diunduh sebagai PDF.',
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
  const _SongPicker({required this.state});

  final AppState state;

  @override
  State<_SongPicker> createState() => _SongPickerState();
}

class _SongPickerState extends State<_SongPicker> {
  String _query = '';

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
          listenable: state,
          builder: (context, _) {
            final results = SongRepository.search(state.songs, _query);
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
                        '${state.cell.items.length} dipilih',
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
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
                    itemCount: results.length,
                    itemBuilder: (context, i) {
                      final song = results[i];
                      final picked = state.inCell(song.id);
                      return CheckboxListTile(
                        value: picked,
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
                        onChanged: (_) => state.toggleCell(song.id),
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
