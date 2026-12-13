import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/song_repository.dart';
import '../models/song.dart';
import '../services/app_state.dart';
import '../theme/app_colors.dart';
import '../widgets/ktm_logo.dart';
import 'group_screen.dart';
import 'song_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.state});

  final AppState state;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;
  final _search = TextEditingController();
  String _query = '';
  String? _category;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<String> _categories(List<Song> songs) {
    final counts = <String, int>{};
    for (final s in songs) {
      counts[s.category] = (counts[s.category] ?? 0) + 1;
    }
    final list = counts.keys.toList()
      ..sort((a, b) => counts[b]!.compareTo(counts[a]!));
    return list;
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: ListenableBuilder(
        listenable: widget.state,
        builder: (context, _) {
          final favorites = _tab == 1;
          final base = favorites
              ? widget.state.favoriteSongs
              : widget.state.songs;
          final filtered = _category == null
              ? base
              : base.where((s) => s.category == _category).toList();
          final results = SongRepository.search(filtered, _query);

          return Scaffold(
            body: _tab == 2
                ? SelTab(state: widget.state, group: widget.state.group)
                : Column(
                    children: [
                      _Header(
                        title: favorites ? 'Favorit' : 'Buku Lagu',
                        subtitle: favorites
                            ? '${widget.state.favoriteSongs.length} lagu tersimpan'
                            : '${widget.state.songs.length} lagu · Buku Camping KTM',
                        controller: _search,
                        query: _query,
                        onQuery: (v) => setState(() => _query = v),
                      ),
                      if (!favorites)
                        _CategoryBar(
                          categories: _categories(widget.state.songs),
                          selected: _category,
                          onSelected: (c) => setState(() => _category = c),
                        ),
                      Expanded(
                        child: results.isEmpty
                            ? _EmptyState(
                                favorites: favorites,
                                searching: _query.isNotEmpty,
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  8,
                                  16,
                                  24,
                                ),
                                itemCount: results.length,
                                itemBuilder: (context, i) => _SongTile(
                                  song: results[i],
                                  state: widget.state,
                                ),
                              ),
                      ),
                    ],
                  ),
            bottomNavigationBar: DecoratedBox(
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: AppColors.line)),
              ),
              child: NavigationBar(
                selectedIndex: _tab,
                onDestinationSelected: (i) => setState(() => _tab = i),
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.menu_book_outlined),
                    selectedIcon: Icon(Icons.menu_book_rounded),
                    label: 'Lagu',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.favorite_outline_rounded),
                    selectedIcon: Icon(Icons.favorite_rounded),
                    label: 'Favorit',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.groups_outlined),
                    selectedIcon: Icon(Icons.groups_rounded),
                    label: 'Sel',
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.title,
    required this.subtitle,
    required this.controller,
    required this.query,
    required this.onQuery,
  });

  final String title;
  final String subtitle;
  final TextEditingController controller;
  final String query;
  final ValueChanged<String> onQuery;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Container(
      padding: EdgeInsets.fromLTRB(20, top + 14, 20, 20),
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontFamily: AppFonts.serif,
                        fontWeight: FontWeight.w600,
                        fontSize: 30,
                        color: AppColors.white,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.white.withValues(alpha: 0.72),
                      ),
                    ),
                  ],
                ),
              ),
              const KtmLogo(size: 44),
            ],
          ),
          const SizedBox(height: 18),
          TextField(
            controller: controller,
            onChanged: onQuery,
            textInputAction: TextInputAction.search,
            cursorColor: AppColors.brown,
            style: const TextStyle(fontSize: 15, color: AppColors.brown),
            decoration: InputDecoration(
              filled: true,
              fillColor: AppColors.white,
              hintText: 'Cari judul atau potongan lirik',
              hintStyle: const TextStyle(color: AppColors.textMuted),
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: AppColors.brownSoft,
              ),
              suffixIcon: query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Hapus',
                      icon: const Icon(Icons.close_rounded),
                      color: AppColors.brownSoft,
                      onPressed: () {
                        controller.clear();
                        onQuery('');
                      },
                    ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: AppColors.gold, width: 2),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryBar extends StatelessWidget {
  const _CategoryBar({
    required this.categories,
    required this.selected,
    required this.onSelected,
  });

  final List<String> categories;
  final String? selected;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    Widget chip(String label, String? value) {
      final isSel = selected == value;
      return Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: Text(label),
          selected: isSel,
          onSelected: (_) => onSelected(value),
        ),
      );
    }

    return SizedBox(
      height: 56,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
        children: [chip('Semua', null), for (final c in categories) chip(c, c)],
      ),
    );
  }
}

class _SongTile extends StatelessWidget {
  const _SongTile({required this.song, required this.state});

  final Song song;
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final fav = state.isFavorite(song.id);
    final src = song.sources.isNotEmpty ? song.sources.first : null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => SongScreen(song: song, state: state),
            ),
          ),
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.line),
            ),
            padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: AppColors.cream,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        src?.numberLabel ?? '',
                        style: const TextStyle(
                          fontFamily: AppFonts.serif,
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                          color: AppColors.brown,
                          height: 1.1,
                        ),
                      ),
                      Text(
                        src == null ? '' : 'Jl. ${src.jilid}',
                        style: const TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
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
                          fontSize: 15.5,
                          color: AppColors.brown,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        [
                          song.category,
                          if (song.firstKey.isNotEmpty)
                            'Nada ${song.firstKey.replaceFirst('1=', '')}',
                          if (song.versions.length > 1)
                            '${song.versions.length} versi',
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
                  tooltip: fav ? 'Hapus dari favorit' : 'Tambah ke favorit',
                  icon: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    transitionBuilder: (c, a) =>
                        ScaleTransition(scale: a, child: c),
                    child: Icon(
                      fav
                          ? Icons.favorite_rounded
                          : Icons.favorite_outline_rounded,
                      key: ValueKey(fav),
                      color: fav ? AppColors.gold : AppColors.textMuted,
                    ),
                  ),
                  onPressed: () => state.toggleFavorite(song.id),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.favorites, required this.searching});

  final bool favorites;
  final bool searching;

  @override
  Widget build(BuildContext context) {
    final (icon, title, body) = searching
        ? (
            Icons.search_off_rounded,
            'Lagu tidak ditemukan',
            'Coba kata lain dari judul atau liriknya.',
          )
        : favorites
        ? (
            Icons.favorite_outline_rounded,
            'Belum ada favorit',
            'Ketuk ikon hati pada lagu untuk menyimpannya di sini.',
          )
        : (Icons.library_music_outlined, 'Katalog kosong', '');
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
              child: Icon(icon, size: 32, color: AppColors.gold),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(
                fontFamily: AppFonts.serif,
                fontWeight: FontWeight.w600,
                fontSize: 20,
                color: AppColors.brown,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              body,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textMuted, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}
