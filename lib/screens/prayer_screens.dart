import 'package:flutter/material.dart';

import '../models/prayer.dart';
import '../services/app_state.dart';
import '../theme/app_colors.dart';

/// Daftar doa untuk kegiatan sel, dikelompokkan.
class PrayerList extends StatelessWidget {
  const PrayerList({
    super.key,
    required this.state,
    this.highlightSyafaat = false,
  });

  final AppState state;

  /// Tandai template Doa Syafaat untuk yang bertugas.
  final bool highlightSyafaat;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Prayer>>(
      future: loadPrayers(),
      builder: (context, snap) {
        final prayers = snap.data;
        if (prayers == null) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.brown),
          );
        }
        final groups = <String, List<Prayer>>{};
        for (final p in prayers) {
          groups.putIfAbsent(p.group, () => []).add(p);
        }
        return ListView(
          padding: EdgeInsets.fromLTRB(
            16,
            12,
            16,
            32 + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            for (final entry in groups.entries) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
                child: Text(
                  entry.key.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 11.5,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
              for (final p in entry.value)
                _PrayerTile(
                  prayer: p,
                  highlight: highlightSyafaat && p.id == 'syafaat',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => PrayerScreen(prayer: p, state: state),
                    ),
                  ),
                ),
            ],
          ],
        );
      },
    );
  }
}

class _PrayerTile extends StatelessWidget {
  const _PrayerTile({
    required this.prayer,
    required this.highlight,
    required this.onTap,
  });

  final Prayer prayer;
  final bool highlight;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: highlight ? AppColors.cream : AppColors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: highlight ? AppColors.gold : AppColors.line,
              ),
            ),
            padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(
                    color: AppColors.cream,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.local_florist_outlined,
                    color: AppColors.gold,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        prayer.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: AppColors.brown,
                        ),
                      ),
                      if (prayer.subtitle.isNotEmpty)
                        Text(
                          highlight
                              ? 'Untuk petugas syafaat · ${prayer.subtitle}'
                              : prayer.subtitle,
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
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Halaman baca satu doa.
class PrayerScreen extends StatelessWidget {
  const PrayerScreen({super.key, required this.prayer, required this.state});

  final Prayer prayer;
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final size = state.lyricFontSize;
        final body = TextStyle(
          fontSize: size,
          height: 1.6,
          color: AppColors.brownDeep,
          letterSpacing: 0,
        );
        return Scaffold(
          backgroundColor: AppColors.white,
          appBar: AppBar(
            backgroundColor: AppColors.brown,
            foregroundColor: AppColors.white,
            title: Text(
              prayer.title,
              style: const TextStyle(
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
          body: SafeArea(
            top: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 40),
                  children: [
                    if (prayer.subtitle.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          prayer.subtitle,
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    for (final b in prayer.blocks) _block(b, body, size),
                    const SizedBox(height: 28),
                    const Divider(color: AppColors.line),
                    Text(
                      'Sumber: ${prayer.source}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                        height: 1.4,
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

  Widget _block(PrayerBlock b, TextStyle body, double size) {
    switch (b.type) {
      case PrayerBlockType.head:
        return Padding(
          padding: EdgeInsets.only(top: size * 1.3, bottom: 4),
          child: Text(
            b.text,
            style: TextStyle(
              fontFamily: AppFonts.serif,
              fontWeight: FontWeight.w700,
              fontSize: size + 3,
              color: AppColors.brown,
            ),
          ),
        );
      case PrayerBlockType.note:
        return Padding(
          padding: const EdgeInsets.only(top: 6, bottom: 2),
          child: Text(
            b.text,
            style: body.copyWith(
              fontSize: size - 2,
              fontStyle: FontStyle.italic,
              color: AppColors.goldInk,
              height: 1.45,
            ),
          ),
        );
      case PrayerBlockType.resp:
        return Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 6),
          child: Text(
            b.text,
            style: body.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.brown,
            ),
          ),
        );
      case PrayerBlockType.center:
        return Padding(
          padding: EdgeInsets.symmetric(vertical: size * 0.5),
          child: Text(b.text, textAlign: TextAlign.center, style: body),
        );
      case PrayerBlockType.text:
        return Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(b.text, style: body),
        );
    }
  }
}
