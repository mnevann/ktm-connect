import 'dart:convert';

/// Satu lagu di daftar sel: lagu mana dan versi (jilid) mana.
class CellItem {
  final String songId;
  final int versionIndex;
  const CellItem(this.songId, this.versionIndex);

  Map<String, dynamic> toJson() => {'id': songId, 'v': versionIndex};
  factory CellItem.fromJson(Map<String, dynamic> j) =>
      CellItem(j['id'] as String, (j['v'] as num?)?.toInt() ?? 0);
}

/// Daftar lagu untuk kegiatan sel, disimpan lokal di perangkat.
class CellList {
  final String title;
  final List<CellItem> items;

  const CellList({required this.title, required this.items});

  factory CellList.empty() =>
      CellList(title: defaultCellTitle(DateTime.now()), items: const []);

  CellList copyWith({String? title, List<CellItem>? items}) =>
      CellList(title: title ?? this.title, items: items ?? this.items);

  String encode() => jsonEncode({
    'title': title,
    'items': items.map((i) => i.toJson()).toList(),
  });

  factory CellList.decode(String? raw) {
    if (raw == null || raw.isEmpty) return CellList.empty();
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      return CellList(
        title: (j['title'] as String?)?.trim().isNotEmpty == true
            ? j['title'] as String
            : defaultCellTitle(DateTime.now()),
        items: (j['items'] as List? ?? [])
            .map((e) => CellItem.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
    } catch (_) {
      return CellList.empty();
    }
  }
}

/// Mengikuti contoh "LAGU TL (08-10-26)": tanggal dd-mm-yy.
String defaultCellTitle(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return 'LAGU SEL (${two(d.day)}-${two(d.month)}-${two(d.year % 100)})';
}
