/// Peran dalam kegiatan sel. Satu anggota boleh punya lebih dari satu.
enum CellRole {
  wl('wl', 'Worship Leader', 'WL'),
  musician('musician', 'Pemusik', 'Pemusik'),
  intercessor('intercessor', 'Doa Syafaat', 'Syafaat');

  const CellRole(this.id, this.label, this.short);
  final String id;
  final String label;
  final String short;

  static CellRole? fromId(String id) {
    for (final r in values) {
      if (r.id == id) return r;
    }
    return null;
  }
}

class GroupMember {
  final String userId;
  final String name;
  final Set<CellRole> roles;
  const GroupMember({
    required this.userId,
    required this.name,
    required this.roles,
  });

  factory GroupMember.fromJson(Map<String, dynamic> j) => GroupMember(
    userId: j['user_id'] as String,
    name: j['display_name'] as String,
    roles: ((j['roles'] as List?) ?? const [])
        .map((r) => CellRole.fromId(r as String))
        .whereType<CellRole>()
        .toSet(),
  );
}

class CellGroup {
  final String id;
  final String name;
  final String inviteCode;
  const CellGroup({
    required this.id,
    required this.name,
    required this.inviteCode,
  });

  factory CellGroup.fromJson(Map<String, dynamic> j) => CellGroup(
    id: j['id'] as String,
    name: j['name'] as String,
    inviteCode: j['invite_code'] as String,
  );
}
