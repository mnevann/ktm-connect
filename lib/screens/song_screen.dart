import 'package:flutter/material.dart';

import '../models/cell_controller.dart';
import '../models/song.dart';
import '../services/group_service.dart';
import '../services/app_state.dart';
import '../theme/app_colors.dart';
import '../utils/chord_utils.dart';
import '../widgets/chord_sheet.dart';

class SongScreen extends StatefulWidget {
  const SongScreen({super.key, required this.song, required this.state});

  final Song song;
  final AppState state;

  @override
  State<SongScreen> createState() => _SongScreenState();
}

class _SongScreenState extends State<SongScreen> {
  int _versionIndex = 0;
  int _transpose = 0;
  bool _showChords = true;

  Song get song => widget.song;

  void _shift(int d) =>
      setState(() => _transpose = ((_transpose + d + 6) % 12 + 12) % 12 - 6);

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([widget.state, widget.state.group]),
      builder: (context, _) {
        final version = song.versions[_versionIndex];
        final preferFlat = keyPrefersFlat(version.key);
        final fav = widget.state.isFavorite(song.id);
        final group = widget.state.group;
        // Di grup, hanya WL yang menambah lagu ke daftar bersama.
        // Lagu sel hanya ada di dalam grup, dan hanya WL / Pelayan Sel
        // yang bisa menambah lagu.
        final CellListController? cellList =
            group.joined && group.canEditSetlist
            ? GroupCellController(group)
            : null;
        final inCell = cellList?.contains(song.id) ?? false;
        final fontSize = widget.state.lyricFontSize;
        final key = transposeKey(
          version.key,
          _transpose,
          preferFlat: preferFlat,
        ).replaceFirst(RegExp(r'^1\s*=\s*'), '');

        return Scaffold(
          body: CustomScrollView(
            slivers: [
              SliverAppBar(
                pinned: true,
                expandedHeight: 148,
                backgroundColor: AppColors.brown,
                foregroundColor: AppColors.white,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(
                    bottom: Radius.circular(24),
                  ),
                ),
                actions: [
                  IconButton(
                    tooltip: _showChords
                        ? 'Sembunyikan chord'
                        : 'Tampilkan chord',
                    icon: Icon(
                      _showChords
                          ? Icons.music_note_rounded
                          : Icons.music_off_rounded,
                    ),
                    onPressed: () => setState(() => _showChords = !_showChords),
                  ),
                  // Lagu tambahan tidak ada di katalog, jadi tidak difavoritkan.
                  if (!song.extra)
                    IconButton(
                      tooltip: fav ? 'Hapus dari favorit' : 'Tambah ke favorit',
                      icon: Icon(
                        fav
                            ? Icons.favorite_rounded
                            : Icons.favorite_outline_rounded,
                        color: fav ? AppColors.gold : AppColors.white,
                      ),
                      onPressed: () => widget.state.toggleFavorite(song.id),
                    ),
                  if (cellList != null)
                    IconButton(
                      tooltip: inCell
                          ? 'Hapus dari lagu sel'
                          : 'Tambah ke lagu sel',
                      icon: Icon(
                        inCell
                            ? Icons.playlist_add_check_rounded
                            : Icons.playlist_add_rounded,
                        color: inCell ? AppColors.gold : AppColors.white,
                      ),
                      onPressed: () {
                        cellList.toggle(song.id, versionIndex: _versionIndex);
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            SnackBar(
                              behavior: SnackBarBehavior.floating,
                              backgroundColor: AppColors.brownDeep,
                              content: Text(
                                inCell
                                    ? 'Dihapus dari lagu sel'
                                    : 'Ditambahkan ke lagu sel',
                              ),
                            ),
                          );
                      },
                    ),
                  const SizedBox(width: 4),
                ],
                flexibleSpace: FlexibleSpaceBar(
                  titlePadding: const EdgeInsetsDirectional.only(
                    start: 56,
                    end: 140,
                    bottom: 16,
                  ),
                  title: Text(
                    song.displayTitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: AppFonts.serif,
                      fontWeight: FontWeight.w600,
                      color: AppColors.white,
                      fontSize: 20,
                      height: 1.15,
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _MetaPill(
                        icon: Icons.bookmark_outline_rounded,
                        text: song.category,
                      ),
                      if ((version.style ?? '').isNotEmpty)
                        _MetaPill(
                          icon: Icons.graphic_eq_rounded,
                          text: version.style!,
                        ),
                      if (song.versions.length == 1)
                        _MetaPill(
                          icon: Icons.menu_book_outlined,
                          text: song.sourceLabel,
                        ),
                    ],
                  ),
                ),
              ),
              if (song.versions.length > 1)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                    child: _VersionPicker(
                      versions: song.versions,
                      index: _versionIndex,
                      onChanged: (i) => setState(() {
                        _versionIndex = i;
                        _transpose = 0;
                      }),
                    ),
                  ),
                ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
                sliver: SliverToBoxAdapter(
                  child: ChordSheet(
                    chordPro: version.chordPro,
                    transpose: _transpose,
                    preferFlat: preferFlat,
                    fontSize: fontSize,
                    showChords: _showChords,
                  ),
                ),
              ),
            ],
          ),
          floatingActionButtonLocation:
              FloatingActionButtonLocation.centerFloat,
          floatingActionButton: _ControlBar(
            keyLabel: key.isEmpty ? '–' : key,
            transpose: _transpose,
            fontSize: fontSize,
            onTranspose: _shift,
            onReset: () => setState(() => _transpose = 0),
            onFont: (d) => widget.state.setLyricFontSize(fontSize + d),
          ),
        );
      },
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.brownSoft),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.brownSoft,
            ),
          ),
        ],
      ),
    );
  }
}

class _VersionPicker extends StatelessWidget {
  const _VersionPicker({
    required this.versions,
    required this.index,
    required this.onChanged,
  });

  final List<SongVersion> versions;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          for (var i = 0; i < versions.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  decoration: BoxDecoration(
                    color: i == index ? AppColors.white : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: i == index
                        ? [
                            BoxShadow(
                              color: AppColors.brown.withValues(alpha: 0.08),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    versions[i].label.isEmpty
                        ? 'Versi ${i + 1}'
                        : versions[i].label,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: i == index ? AppColors.brown : AppColors.textMuted,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ControlBar extends StatelessWidget {
  const _ControlBar({
    required this.keyLabel,
    required this.transpose,
    required this.fontSize,
    required this.onTranspose,
    required this.onReset,
    required this.onFont,
  });

  final String keyLabel;
  final int transpose;
  final double fontSize;
  final ValueChanged<int> onTranspose;
  final VoidCallback onReset;
  final ValueChanged<double> onFont;

  @override
  Widget build(BuildContext context) {
    final t = transpose == 0
        ? 'Nada dasar'
        : (transpose > 0 ? '+$transpose' : '$transpose');
    Widget btn(IconData icon, String tip, VoidCallback? onTap) => IconButton(
      tooltip: tip,
      onPressed: onTap,
      icon: Icon(icon, size: 22),
      color: AppColors.white,
      disabledColor: AppColors.white.withValues(alpha: 0.3),
      visualDensity: VisualDensity.compact,
    );

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.brown,
        borderRadius: BorderRadius.circular(40),
        boxShadow: [
          BoxShadow(
            color: AppColors.brownDeep.withValues(alpha: 0.35),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          btn(Icons.remove_rounded, 'Turun ½ nada', () => onTranspose(-1)),
          GestureDetector(
            onTap: onReset,
            child: Container(
              constraints: const BoxConstraints(minWidth: 76),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.gold,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    keyLabel,
                    style: const TextStyle(
                      fontFamily: AppFonts.serif,
                      fontWeight: FontWeight.w700,
                      fontSize: 17,
                      color: AppColors.white,
                      height: 1.15,
                    ),
                  ),
                  Text(
                    t,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: AppColors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
          btn(Icons.add_rounded, 'Naik ½ nada', () => onTranspose(1)),
          Container(
            width: 1,
            height: 26,
            margin: const EdgeInsets.symmetric(horizontal: 6),
            color: AppColors.white.withValues(alpha: 0.2),
          ),
          btn(
            Icons.text_decrease_rounded,
            'Perkecil tulisan',
            fontSize <= 12 ? null : () => onFont(-2),
          ),
          btn(
            Icons.text_increase_rounded,
            'Perbesar tulisan',
            fontSize >= 32 ? null : () => onFont(2),
          ),
        ],
      ),
    );
  }
}
