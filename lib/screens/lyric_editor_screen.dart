import 'dart:math';

import 'package:flutter/material.dart';

import '../models/song.dart';
import '../models/styled_text.dart';
import '../services/group_service.dart';
import '../theme/app_colors.dart';
import '../utils/lyrics.dart';
import '../widgets/styled_text_field.dart';
import 'group_screen.dart' show confirm;

/// Menulis lagu tambahan, atau mengedit lirik satu lagu khusus untuk Sel ini.
class LyricEditorScreen extends StatefulWidget {
  const LyricEditorScreen({
    super.key,
    required this.group,
    this.song,
    this.versionIndex = 0,
  });

  final GroupService group;

  /// Kosong = lagu baru.
  final Song? song;
  final int versionIndex;

  @override
  State<LyricEditorScreen> createState() => _LyricEditorScreenState();
}

class _LyricEditorScreenState extends State<LyricEditorScreen> {
  late final GroupLyric? _saved = widget.song == null
      ? null
      : widget.group.lyricFor(widget.song!.id, widget.versionIndex);
  late final LyricDoc _initial = _initialDoc();
  late final _title = StyledTextController(
    _initial.title,
    emptyStyle: LyricDoc.titleStyle,
  );
  late final _body = StyledTextController(_initial.body);
  late final _key = TextEditingController(text: _saved?.songKey ?? '');
  final _titleFocus = FocusNode();
  late StyledTextController _active = _body;
  late final String _before = _snapshot();
  bool _busy = false;
  bool _done = false;
  String? _error;

  bool get _isNew => widget.song == null;
  bool get _extra => widget.song?.extra ?? true;

  LyricDoc _initialDoc() {
    final song = widget.song;
    if (song == null) {
      return LyricDoc(StyledText.plain(''), StyledText.plain(''));
    }
    return _saved?.doc ??
        LyricDoc.initial(
          song.displayTitle,
          lyricLines(song.versions[widget.versionIndex].chordPro),
        );
  }

  String _snapshot() =>
      '${_title.content.toJson()}|${_body.content.toJson()}|${_key.text}';

  @override
  void initState() {
    super.initState();
    _before; // simpan keadaan awal sebelum ada ketikan
    _titleFocus.addListener(() {
      final next = _titleFocus.hasFocus ? _title : _body;
      if (next != _active) setState(() => _active = next);
    });
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    _key.dispose();
    _titleFocus.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action, String failure) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
      if (!mounted) return;
      _done = true;
      Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = failure;
      });
    }
  }

  Future<void> _save() async {
    final doc = LyricDoc(_title.content.trim(), _body.content);
    if (doc.title.isBlank || doc.body.isBlank) {
      setState(() => _error = 'Isi judul dan liriknya dulu.');
      return;
    }
    await _run(() async {
      final group = widget.group;
      final id = widget.song?.id ?? _newId();
      await group.saveLyric(
        GroupLyric(
          songId: id,
          versionIndex: widget.versionIndex,
          extra: _extra,
          songKey: _key.text.trim(),
          doc: doc,
        ),
      );
      if (_isNew) await group.addToSetlist(id);
    }, 'Gagal menyimpan. Cek internet lalu coba lagi.');
  }

  static String _newId() {
    final r = Random.secure();
    return 'x-${[for (var i = 0; i < 20; i++) r.nextInt(16).toRadixString(16)].join()}';
  }

  Future<void> _remove() async {
    final ok = await confirm(
      context,
      title: _extra ? 'Hapus lagu ini?' : 'Kembalikan ke lirik asli?',
      body: _extra
          ? 'Lagu tambahan ini akan dihapus dari Sel untuk semua anggota.'
          : 'Hasil edit akan dihapus dan liriknya kembali seperti di buku.',
      action: _extra ? 'Hapus' : 'Kembalikan',
    );
    if (!ok || !mounted) return;
    await _run(
      () => widget.group.deleteLyric(_saved!),
      'Gagal tersambung ke server. Coba lagi.',
    );
  }

  Future<void> _leave() async {
    if (_busy) return;
    final ok = await confirm(
      context,
      title: 'Buang perubahan?',
      body: 'Perubahan yang belum disimpan akan hilang.',
      action: 'Buang',
    );
    if (!ok || !mounted) return;
    _done = true;
    Navigator.of(context).pop();
  }

  InputDecoration _deco(String label, [String? hint]) => InputDecoration(
    labelText: label,
    hintText: hint,
    hintMaxLines: 6,
    alignLabelWithHint: true,
    floatingLabelBehavior: FloatingLabelBehavior.always,
    hintStyle: const TextStyle(
      color: AppColors.textMuted,
      fontWeight: FontWeight.w400,
      decoration: TextDecoration.none,
    ),
    filled: true,
    fillColor: AppColors.white,
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.line),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.gold, width: 1.5),
    ),
  );

  @override
  Widget build(BuildContext context) {
    const lyric = TextStyle(
      fontSize: 16,
      height: 1.55,
      letterSpacing: 0,
      color: AppColors.brownDeep,
    );
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_done || _snapshot() == _before) {
          _done = true;
          Navigator.of(context).pop();
        } else {
          _leave();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.white,
        appBar: AppBar(
          backgroundColor: AppColors.brown,
          foregroundColor: AppColors.white,
          title: Text(
            _isNew ? 'Lagu baru' : 'Edit lirik',
            style: const TextStyle(
              fontFamily: AppFonts.serif,
              fontWeight: FontWeight.w600,
              fontSize: 20,
            ),
          ),
          actions: [
            if (_saved != null)
              IconButton(
                tooltip: _extra ? 'Hapus lagu' : 'Kembalikan ke lirik asli',
                icon: Icon(
                  _extra ? Icons.delete_outline_rounded : Icons.restore_rounded,
                ),
                onPressed: _busy ? null : _remove,
              ),
            Padding(
              padding: const EdgeInsets.only(right: 12, left: 4),
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.gold,
                  foregroundColor: AppColors.brownDeep,
                ),
                onPressed: _busy ? null : _save,
                child: Text(_busy ? 'Menyimpan…' : 'Simpan'),
              ),
            ),
          ],
        ),
        body: Column(
          children: [
            StyleToolbar(controller: _active),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: Text(
                  _error!,
                  style: const TextStyle(color: Color(0xFFB3261E)),
                ),
              ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 680),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 48),
                    children: [
                      TextField(
                        controller: _title,
                        focusNode: _titleFocus,
                        autofocus: _isNew,
                        textCapitalization: TextCapitalization.words,
                        cursorColor: AppColors.brown,
                        style: lyric.copyWith(fontSize: 17),
                        decoration: _deco('Judul'),
                      ),
                      if (_extra) ...[
                        const SizedBox(height: 16),
                        TextField(
                          controller: _key,
                          maxLength: 20,
                          cursorColor: AppColors.brown,
                          style: lyric,
                          decoration: _deco(
                            'Nada dasar (boleh kosong)',
                            'mis. G',
                          ).copyWith(counterText: ''),
                        ),
                      ],
                      const SizedBox(height: 16),
                      TextField(
                        controller: _body,
                        minLines: 12,
                        maxLines: null,
                        keyboardType: TextInputType.multiline,
                        textCapitalization: TextCapitalization.sentences,
                        cursorColor: AppColors.brown,
                        style: lyric,
                        decoration: _deco('Lirik', 'Tulis liriknya di sini'),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _extra
                            ? 'Blok teks dulu untuk mengatur tebal, garis '
                                  'bawah, atau warna. Chord boleh ditulis di '
                                  'dalam kurung siku, misalnya [G]. Chord '
                                  'hanya muncul di halaman Pemusik. Lagu ini '
                                  'hanya terlihat oleh anggota Sel ini.'
                            : 'Blok teks dulu untuk mengatur tebal, garis '
                                  'bawah, atau warna. Hasil edit hanya berlaku '
                                  'di Sel ini, dan chord di halaman Pemusik '
                                  'tidak berubah.',
                        style: const TextStyle(
                          fontSize: 12.5,
                          height: 1.45,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
