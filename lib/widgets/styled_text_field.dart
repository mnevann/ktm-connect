import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/styled_text.dart';
import '../theme/app_colors.dart';

/// Mengubah [StyledText] menjadi span. [base] dipakai untuk gaya bawaan.
TextSpan styledSpan(StyledText t, TextStyle base) => TextSpan(
  style: base,
  children: [
    for (final r in t.runs)
      TextSpan(
        text: r.text,
        style: TextStyle(
          fontWeight: r.bold ? FontWeight.w700 : null,
          decoration: r.underline ? TextDecoration.underline : null,
          color: r.color.argb == null ? null : Color(r.color.argb!),
        ),
      ),
  ],
);

/// Controller TextField yang menyimpan gaya tiap huruf dan menjaganya tetap
/// menempel saat teks diketik, dihapus, ditempel, atau dikoreksi otomatis.
class StyledTextController extends TextEditingController {
  StyledTextController(StyledText initial, {this.emptyStyle = LyricStyle.plain})
    : _styles = [...initial.styles],
      super(text: initial.text);

  /// Gaya huruf pertama kalau kolomnya masih kosong.
  final int emptyStyle;
  List<int> _styles;

  /// Gaya untuk huruf berikutnya, dipilih saat tidak ada teks yang diblok.
  int? _typing;

  StyledText get content => StyledText(text, [..._styles]);

  @override
  set value(TextEditingValue next) {
    final old = value;
    if (next.text != old.text) {
      _splice(old.text, next);
      _typing = null;
    } else if (next.selection.start != old.selection.start ||
        next.selection.end != old.selection.end) {
      // Hanya posisi yang dibandingkan: browser bisa mengirim ulang kursor
      // yang sama dengan affinity berbeda.
      _typing = null;
    }
    super.value = next;
  }

  void _splice(String before, TextEditingValue next) {
    final after = next.text;
    // Kursor baru ada tepat setelah teks yang disisipkan, jadi bagian di
    // belakang kursor pasti tidak berubah.
    final cursor = next.selection.isValid ? next.selection.end : after.length;
    final maxSuffix = math.min(before.length, after.length - cursor);
    var suffix = 0;
    while (suffix < maxSuffix &&
        before[before.length - 1 - suffix] ==
            after[after.length - 1 - suffix]) {
      suffix++;
    }
    final maxPrefix = math.min(before.length, after.length) - suffix;
    var prefix = 0;
    while (prefix < maxPrefix && before[prefix] == after[prefix]) {
      prefix++;
    }
    final removedEnd = before.length - suffix;
    final inserted = after.substring(prefix, after.length - suffix);
    var style = _typing ?? _styleAt(before, prefix, removedEnd);
    final fresh = <int>[];
    for (var i = 0; i < inserted.length; i++) {
      fresh.add(style);
      // Baris baru mulai lagi dengan gaya biasa (mis. setelah "Reff:").
      if (inserted[i] == '\n') style = LyricStyle.plain;
    }
    _styles = [
      ..._styles.sublist(0, prefix),
      ...fresh,
      ..._styles.sublist(removedEnd),
    ];
  }

  int _styleAt(String s, int at, int removedEnd) {
    if (removedEnd > at) return _styles[at];
    if (at > 0 && s[at - 1] != '\n') return _styles[at - 1];
    if (at < s.length && s[at] != '\n') return _styles[at];
    return s.isEmpty ? emptyStyle : LyricStyle.plain;
  }

  /// Gaya yang sedang aktif, untuk tombol di toolbar.
  int get activeStyle {
    if (_typing != null) return _typing!;
    final sel = selection;
    if (!sel.isValid) return text.isEmpty ? emptyStyle : LyricStyle.plain;
    if (sel.isCollapsed) return _styleAt(text, sel.start, sel.start);
    var all = _styles[sel.start];
    for (var i = sel.start; i < sel.end; i++) {
      if (text[i] == '\n') continue;
      final both = all & _styles[i] & (LyricStyle.bold | LyricStyle.underline);
      all = LyricStyle.withColor(both, LyricStyle.colorOf(all));
    }
    return all;
  }

  void toggle(int flag) {
    final on = activeStyle & flag == 0;
    _apply((s) => on ? s | flag : s & ~flag);
  }

  void setColor(LyricColor c) => _apply((s) => LyricStyle.withColor(s, c));

  void _apply(int Function(int) change) {
    final sel = selection;
    if (!sel.isValid || sel.isCollapsed) {
      _typing = change(activeStyle);
    } else {
      for (var i = sel.start; i < sel.end; i++) {
        _styles[i] = change(_styles[i]);
      }
    }
    notifyListeners();
  }

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) => styledSpan(content, style ?? const TextStyle());
}

/// Tombol tebal, garis bawah, dan warna untuk [controller].
class StyleToolbar extends StatelessWidget {
  const StyleToolbar({super.key, required this.controller});

  final StyledTextController controller;

  @override
  Widget build(BuildContext context) {
    // TextFieldTapRegion + ExcludeFocus: keyboard dan blok teks tetap ada
    // waktu tombolnya diketuk.
    return TextFieldTapRegion(
      child: ExcludeFocus(
        child: ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            final style = controller.activeStyle;
            return Material(
              color: AppColors.cream,
              child: SizedBox(
                width: double.infinity,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: [
                      _toggle(
                        Icons.format_bold_rounded,
                        'Tebal',
                        LyricStyle.bold,
                        style,
                      ),
                      _toggle(
                        Icons.format_underlined_rounded,
                        'Garis bawah',
                        LyricStyle.underline,
                        style,
                      ),
                      Container(
                        width: 1,
                        height: 26,
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                        color: AppColors.goldLight,
                      ),
                      for (final c in LyricColor.values)
                        _swatch(c, LyricStyle.colorOf(style) == c),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _toggle(IconData icon, String tip, int flag, int style) {
    final on = style & flag != 0;
    return IconButton(
      tooltip: tip,
      isSelected: on,
      style: IconButton.styleFrom(
        backgroundColor: on ? AppColors.brown : Colors.transparent,
        foregroundColor: on ? AppColors.white : AppColors.brown,
      ),
      icon: Icon(icon),
      onPressed: () => controller.toggle(flag),
    );
  }

  Widget _swatch(LyricColor c, bool selected) => IconButton(
    tooltip: 'Warna ${c.label.toLowerCase()}',
    isSelected: selected,
    icon: Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Color(c.argb ?? 0xFF000000),
        border: Border.all(
          color: selected ? AppColors.gold : AppColors.white,
          width: 3,
        ),
      ),
      child: selected
          ? const Icon(Icons.check_rounded, size: 14, color: AppColors.white)
          : null,
    ),
    onPressed: () => controller.setColor(c),
  );
}
