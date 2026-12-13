import 'dart:convert';

import 'package:flutter/services.dart';

/// Jenis baris dalam teks doa.
enum PrayerBlockType { text, note, head, resp, center }

class PrayerBlock {
  final PrayerBlockType type;
  final String text;
  const PrayerBlock(this.type, this.text);

  factory PrayerBlock.fromJson(Map<String, dynamic> j) => PrayerBlock(
    PrayerBlockType.values.firstWhere(
      (t) => t.name == j['t'],
      orElse: () => PrayerBlockType.text,
    ),
    j['v'] as String,
  );
}

class Prayer {
  final String id;
  final String group;
  final String title;
  final String subtitle;
  final String source;
  final List<PrayerBlock> blocks;

  const Prayer({
    required this.id,
    required this.group,
    required this.title,
    required this.subtitle,
    required this.source,
    required this.blocks,
  });

  factory Prayer.fromJson(Map<String, dynamic> j) => Prayer(
    id: j['id'] as String,
    group: j['group'] as String,
    title: j['title'] as String,
    subtitle: j['subtitle'] as String? ?? '',
    source: j['source'] as String? ?? '',
    blocks: (j['blocks'] as List)
        .map((b) => PrayerBlock.fromJson(b as Map<String, dynamic>))
        .toList(),
  );
}

List<Prayer>? _cache;

Future<List<Prayer>> loadPrayers() async {
  if (_cache != null) return _cache!;
  final raw = await rootBundle.loadString('assets/data/doa.json');
  final j = jsonDecode(raw) as Map<String, dynamic>;
  return _cache = (j['prayers'] as List)
      .map((e) => Prayer.fromJson(e as Map<String, dynamic>))
      .toList();
}
