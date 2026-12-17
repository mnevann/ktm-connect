import 'package:flutter/material.dart';

import '../models/cell_controller.dart';
import '../models/song.dart';
import '../models/styled_text.dart';
import '../services/app_state.dart';
import '../services/cell_pdf_export.dart';
import '../theme/app_colors.dart';
import '../utils/lyrics.dart';
import '../widgets/styled_text_field.dart';
import 'lyric_editor_screen.dart';

/// Lirik semua lagu sel, tanpa chord, untuk dipegang anggota saat bernyanyi.
class CellLyricsScreen extends StatefulWidget {
  const CellLyricsScreen({
    super.key,
    required this.state,
    required this.controller,
  });

  final AppState state;
  final CellListController controller;

  @override
  State<CellLyricsScreen> createState() => _CellLyricsScreenState();
}

class _CellLyricsScreenState extends State<CellLyricsScreen> {
  bool _editing = false;

  AppState get state => widget.state;
  CellListController get controller => widget.controller;

  void _openEditor([Song? song, SongVersion? version]) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => LyricEditorScreen(
            group: controller.lyricGroup!,
            song: song,
            versionIndex: song == null ? 0 : song.versions.indexOf(version!),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([state, controller]),
      builder: (context, _) {
        final songs = controller.songs;
        final size = state.lyricFontSize;
        final canEdit = controller.lyricGroup != null && controller.canEdit;
        final editing = _editing && canEdit;
        return Scaffold(
          backgroundColor: AppColors.white,
          appBar: AppBar(
            backgroundColor: AppColors.brown,
            foregroundColor: AppColors.white,
            title: const Text(
              'Lirik Lagu Sel',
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
              IconButton(
                tooltip: 'Download PDF',
                icon: const Icon(Icons.picture_as_pdf_outlined),
                onPressed: () => downloadCellPdf(context, controller),
              ),
            ],
          ),
          floatingActionButton: canEdit
              ? FloatingActionButton.extended(
                  backgroundColor: AppColors.brown,
                  foregroundColor: AppColors.white,
                  icon: Icon(
                    editing ? Icons.check_rounded : Icons.edit_outlined,
                  ),
                  label: Text(editing ? 'Selesai' : 'Edit lirik'),
                  onPressed: () => setState(() => _editing = !editing),
                )
              : null,
          body: SafeArea(
            top: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: ListView(
                  padding: EdgeInsets.fromLTRB(24, 24, 24, canEdit ? 104 : 48),
                  children: [
                    Text(
                      controller.title,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: size + 1,
                        color: AppColors.brown,
                        decoration: TextDecoration.underline,
                        decorationColor: AppColors.brown,
                      ),
                    ),
                    for (var i = 0; i < songs.length; i++)
                      _SongLyrics(
                        number: i + 1,
                        doc:
                            controller.editedLyric(songs[i].$1, songs[i].$2) ??
                            LyricDoc.initial(
                              songs[i].$1.displayTitle,
                              lyricLines(songs[i].$2.chordPro),
                            ),
                        fontSize: size,
                        onEdit: editing
                            ? () => _openEditor(songs[i].$1, songs[i].$2)
                            : null,
                      ),
                    if (editing)
                      Padding(
                        padding: const EdgeInsets.only(top: 32),
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.brown,
                            minimumSize: const Size.fromHeight(48),
                            side: const BorderSide(
                              color: AppColors.gold,
                              width: 1.5,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: _openEditor,
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('Tambah lagu baru'),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SongLyrics extends StatelessWidget {
  const _SongLyrics({
    required this.number,
    required this.doc,
    required this.fontSize,
    this.onEdit,
  });

  final int number;
  final LyricDoc doc;
  final double fontSize;

  /// Terisi saat mode edit.
  final VoidCallback? onEdit;

  StyledText get _numberedTitle {
    final prefix = '$number. ';
    final t = doc.title;
    final style = t.styles.isEmpty ? LyricDoc.titleStyle : t.styles.first;
    return StyledText('$prefix${t.text}', [
      ...List.filled(prefix.length, style),
      ...t.styles,
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final lyric = TextStyle(
      fontSize: fontSize,
      height: 1.55,
      color: AppColors.brownDeep,
      letterSpacing: 0,
    );
    return Padding(
      padding: EdgeInsets.only(top: fontSize * 1.8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text.rich(
                  styledSpan(
                    _numberedTitle,
                    TextStyle(
                      fontSize: fontSize + 1,
                      height: 1.4,
                      color: AppColors.brown,
                      decorationColor: AppColors.gold,
                      decorationThickness: 2,
                    ),
                  ),
                ),
              ),
              if (onEdit != null)
                TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.brown,
                    backgroundColor: AppColors.cream,
                    visualDensity: VisualDensity.compact,
                  ),
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('Edit'),
                ),
            ],
          ),
          SizedBox(height: fontSize * 0.4),
          for (final line in doc.lyricLines)
            if (line.isBlank)
              SizedBox(height: fontSize * 0.9)
            else if (!line.hasStyle &&
                line.text.endsWith(':') &&
                line.text.length < 12)
              Text(
                line.text,
                style: lyric.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.goldInk,
                ),
              )
            else
              Text.rich(styledSpan(line, lyric)),
        ],
      ),
    );
  }
}
