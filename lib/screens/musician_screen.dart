import 'package:flutter/material.dart';

import '../models/cell_controller.dart';
import '../models/song.dart';
import '../services/app_state.dart';
import '../theme/app_colors.dart';
import '../utils/chord_utils.dart';
import '../widgets/chord_sheet.dart';

/// Halaman Pemusik: semua lagu pilihan WL lengkap dengan chord dalam satu
/// halaman. Tiap lagu bisa di-transpose sendiri-sendiri.
class MusicianScreen extends StatelessWidget {
  const MusicianScreen({
    super.key,
    required this.state,
    required this.controller,
  });

  final AppState state;
  final CellListController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([state, controller]),
      builder: (context, _) {
        final songs = controller.songs;
        final size = state.lyricFontSize;
        return Scaffold(
          backgroundColor: AppColors.white,
          appBar: AppBar(
            backgroundColor: AppColors.brown,
            foregroundColor: AppColors.white,
            title: const Text(
              'Chord Pemusik',
              style: TextStyle(
                fontFamily: AppFonts.serif,
                fontWeight: FontWeight.w600,
                fontSize: 20,
              ),
            ),
            actions: [
              IconButton(
                tooltip: 'Perkecil huruf',
                icon: const Icon(Icons.text_decrease_rounded),
                onPressed: () => state.setLyricFontSize(size - 1),
              ),
              IconButton(
                tooltip: 'Perbesar huruf',
                icon: const Icon(Icons.text_increase_rounded),
                onPressed: () => state.setLyricFontSize(size + 1),
              ),
            ],
          ),
          body: songs.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(40),
                    child: Text(
                      'Belum ada lagu dari WL.',
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                  ),
                )
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 48),
                      itemCount: songs.length,
                      itemBuilder: (context, i) => _MusicianSong(
                        number: i + 1,
                        song: songs[i].$1,
                        version: songs[i].$2,
                        state: state,
                        fontSize: size,
                      ),
                    ),
                  ),
                ),
        );
      },
    );
  }
}

class _MusicianSong extends StatelessWidget {
  const _MusicianSong({
    required this.number,
    required this.song,
    required this.version,
    required this.state,
    required this.fontSize,
  });

  final int number;
  final Song song;
  final SongVersion version;
  final AppState state;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final t = state.transposeFor(song.id);
    final preferFlat = keyPrefersFlat(version.key);
    final key = transposeKey(
      version.key,
      t,
      preferFlat: preferFlat,
    ).replaceFirst(RegExp(r'^1\s*=\s*'), '');
    final original = version.key.replaceFirst(RegExp(r'^1\s*=\s*'), '');

    Widget btn(IconData icon, String tip, int delta) => IconButton(
      tooltip: tip,
      visualDensity: VisualDensity.compact,
      color: AppColors.brown,
      icon: Icon(icon),
      onPressed: () => state.setTranspose(song.id, t + delta),
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
            decoration: const BoxDecoration(
              color: AppColors.cream,
              borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
            ),
            child: Row(
              children: [
                Text(
                  '$number',
                  style: const TextStyle(
                    fontFamily: AppFonts.serif,
                    fontWeight: FontWeight.w700,
                    fontSize: 18,
                    color: AppColors.gold,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        song.displayTitle,
                        style: const TextStyle(
                          fontFamily: AppFonts.serif,
                          fontWeight: FontWeight.w700,
                          fontSize: 18,
                          color: AppColors.brown,
                          height: 1.2,
                        ),
                      ),
                      if (original.isNotEmpty && t != 0)
                        Text(
                          'Asli $original · ${t > 0 ? '+' : ''}$t',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                    ],
                  ),
                ),
                btn(Icons.remove_rounded, 'Turunkan nada', -1),
                GestureDetector(
                  onTap: t == 0 ? null : () => state.setTranspose(song.id, 0),
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 44),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.brown,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      key.isEmpty ? '${t > 0 ? '+' : ''}$t' : key,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.goldLight,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                btn(Icons.add_rounded, 'Naikkan nada', 1),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: ChordSheet(
              chordPro: version.chordPro,
              transpose: t,
              preferFlat: preferFlat,
              fontSize: fontSize,
            ),
          ),
        ],
      ),
    );
  }
}
