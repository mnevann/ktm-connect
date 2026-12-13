import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../utils/chord_utils.dart';

/// Lirik + chord. Setiap chord diletakkan tepat di atas suku katanya,
/// dan baris panjang dibungkus per kata sehingga posisi chord tetap pas di HP.
class ChordSheet extends StatelessWidget {
  const ChordSheet({
    super.key,
    required this.chordPro,
    required this.transpose,
    required this.preferFlat,
    required this.fontSize,
    this.showChords = true,
  });

  final String chordPro;
  final int transpose;
  final bool preferFlat;
  final double fontSize;
  final bool showChords;

  @override
  Widget build(BuildContext context) {
    // Gabungkan dengan gaya bawaan supaya ukuran yang diukur sama persis dengan yang digambar.
    final base = DefaultTextStyle.of(context).style;
    final lyricStyle = base.merge(
      TextStyle(
        fontFamily: AppFonts.sans,
        letterSpacing: 0,
        fontSize: fontSize,
        height: 1.25,
        color: AppColors.brown,
        fontWeight: FontWeight.w500,
      ),
    );
    final chordStyle = base.merge(
      TextStyle(
        fontFamily: AppFonts.sans,
        fontSize: fontSize * 0.82,
        height: 1.1,
        color: AppColors.goldInk,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.2,
      ),
    );
    final scaler = MediaQuery.textScalerOf(context);
    final spaceWidth = _measure(' ', lyricStyle, scaler);

    final children = <Widget>[];
    for (final raw in chordPro.split('\n')) {
      final line = parseChordProLine(raw, transpose, preferFlat: preferFlat);
      if (line.isEmpty && line.label == null) {
        children.add(SizedBox(height: fontSize * 0.8));
        continue;
      }
      if (line.label != null) {
        children.add(
          Padding(
            padding: EdgeInsets.only(top: fontSize * 0.9, bottom: 6),
            child: _SectionLabel(line.label!),
          ),
        );
        if (line.isEmpty) continue;
      }
      final widget = _LineView(
        line: line,
        lyricStyle: lyricStyle,
        chordStyle: chordStyle,
        spaceWidth: spaceWidth,
        showChords: showChords,
      );
      children.add(
        Padding(
          padding: EdgeInsets.only(bottom: fontSize * 0.45),
          child: widget,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
  }

  static Size _size(String s, TextStyle style, TextScaler scaler) {
    final tp = TextPainter(
      text: TextSpan(text: s, style: style),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
    )..layout();
    return tp.size;
  }

  static double _measure(String s, TextStyle style, TextScaler scaler) =>
      _size(s, style, scaler).width;
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.goldLight,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(
          fontFamily: AppFonts.sans,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.4,
          color: AppColors.brown,
        ),
      ),
    );
  }
}

class _LineView extends StatelessWidget {
  const _LineView({
    required this.line,
    required this.lyricStyle,
    required this.chordStyle,
    required this.spaceWidth,
    required this.showChords,
  });

  final SheetLine line;
  final TextStyle lyricStyle;
  final TextStyle chordStyle;
  final double spaceWidth;
  final bool showChords;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final withChords = showChords && line.hasChords;
    if (!withChords) {
      return Wrap(
        spacing: spaceWidth,
        children: [
          for (final word in line.words)
            Text(word.map((p) => p.text).join(), style: lyricStyle),
        ],
      );
    }

    // Lebar tiap potongan. Chord boleh "menjorok" ke kanan melewati teksnya
    // (tanpa membuat celah di tengah kata) selama tidak menabrak chord berikutnya.
    final flat = <(int, int)>[];
    for (var w = 0; w < line.words.length; w++) {
      for (var p = 0; p < line.words[w].length; p++) {
        flat.add((w, p));
      }
    }
    final textW = <double>[];
    final chordW = <double>[];
    for (final (w, p) in flat) {
      final piece = line.words[w][p];
      textW.add(ChordSheet._measure(piece.text, lyricStyle, scaler));
      chordW.add(
        piece.chord == null
            ? 0
            : ChordSheet._measure(piece.chord!, chordStyle, scaler),
      );
    }
    // Potongan di tengah kata pakai lebar persis supaya kata tidak terbelah;
    // potongan terakhir dibulatkan ke atas supaya huruf terakhir tidak terpotong.
    final width = [
      for (var i = 0; i < flat.length; i++)
        (i + 1 < flat.length && flat[i + 1].$1 == flat[i].$1)
            ? textW[i]
            : textW[i].ceilToDouble() + 0.5,
    ];
    for (var i = 0; i < flat.length; i++) {
      if (line.words[flat[i].$1][flat[i].$2].chord == null) continue;
      final need = chordW[i] + _chordGap;
      var avail = textW[i];
      var j = i + 1;
      for (; j < flat.length; j++) {
        if (flat[j].$1 != flat[j - 1].$1) avail += spaceWidth;
        if (line.words[flat[j].$1][flat[j].$2].chord != null) break;
        avail += textW[j];
      }
      final isLast = j >= flat.length;
      if (!isLast && need > avail) width[i] += need - avail;
      if (isLast && textW[i] == 0) width[i] = chordW[i];
    }

    final chordHeight = ChordSheet._size('G', chordStyle, scaler).height;

    var k = 0;
    final wordWidgets = <Widget>[];
    for (final word in line.words) {
      final pieces = <Widget>[];
      for (final piece in word) {
        final w = width[k++];
        pieces.add(
          Stack(
            clipBehavior: Clip.none,
            children: [
              Padding(
                padding: EdgeInsets.only(top: chordHeight),
                child: SizedBox(
                  width: w,
                  child: Text(
                    piece.text,
                    style: lyricStyle,
                    softWrap: false,
                    overflow: TextOverflow.visible,
                  ),
                ),
              ),
              if (piece.chord != null)
                Positioned(
                  left: 0,
                  top: 0,
                  child: Text(piece.chord!, style: chordStyle, softWrap: false),
                ),
            ],
          ),
        );
      }
      wordWidgets.add(
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: pieces,
        ),
      );
    }

    return Wrap(spacing: spaceWidth, runSpacing: 2, children: wordWidgets);
  }

  static const _chordGap = 6.0;
}
