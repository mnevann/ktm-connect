/// Tugas dalam kegiatan sel. Satu anggota boleh punya lebih dari satu.
enum CellRole {
  wl('wl', 'Worship Leader', 'WL'),
  musician('musician', 'Pemusik', 'Pemusik'),
  teacher('teacher', 'Pengajar', 'Pengajar'),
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

/// Kedudukan di grup. Pelayan Sel (ketua) dan Admin hanya bisa didapat
/// dengan kode role, bukan dipilih sendiri.
enum MemberRank {
  member('member', 'Anggota'),
  leader('leader', 'Pelayan Sel'),
  admin('admin', 'Admin');

  const MemberRank(this.id, this.label);
  final String id;
  final String label;

  static MemberRank fromId(String? id) {
    for (final r in values) {
      if (r.id == id) return r;
    }
    return member;
  }
}

class GroupMember {
  final String userId;
  final String name;
  final Set<CellRole> roles;
  final MemberRank rank;
  const GroupMember({
    required this.userId,
    required this.name,
    required this.roles,
    this.rank = MemberRank.member,
  });

  bool get isLeader => rank != MemberRank.member;

  GroupMember copyWith({Set<CellRole>? roles, MemberRank? rank}) => GroupMember(
    userId: userId,
    name: name,
    roles: roles ?? this.roles,
    rank: rank ?? this.rank,
  );

  factory GroupMember.fromJson(Map<String, dynamic> j) => GroupMember(
    userId: j['user_id'] as String,
    name: j['display_name'] as String,
    roles: ((j['roles'] as List?) ?? const [])
        .map((r) => CellRole.fromId(r as String))
        .whereType<CellRole>()
        .toSet(),
    rank: MemberRank.fromId(j['rank'] as String?),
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

/// Nama di daftar evaluasi. Otomatis dibuat saat anggota gabung, dan tetap
/// ada walau anggotanya keluar (riwayatnya tidak hilang).
class EvalPerson {
  final String id;
  final String? userId;
  final String name;
  const EvalPerson({
    required this.id,
    required this.userId,
    required this.name,
  });

  factory EvalPerson.fromJson(Map<String, dynamic> j) => EvalPerson(
    id: j['id'] as String,
    userId: j['user_id'] as String?,
    name: j['name'] as String,
  );
}

/// Satu catatan evaluasi untuk satu tugas pada satu tanggal.
class EvalEntry {
  final String id;
  final String personId;
  final CellRole task;
  final DateTime date;
  final String note;
  final String? updatedBy;
  final DateTime? updatedAt;
  const EvalEntry({
    required this.id,
    required this.personId,
    required this.task,
    required this.date,
    required this.note,
    this.updatedBy,
    this.updatedAt,
  });

  factory EvalEntry.fromJson(Map<String, dynamic> j) => EvalEntry(
    id: j['id'] as String,
    personId: j['person_id'] as String,
    task: CellRole.fromId(j['task'] as String) ?? CellRole.wl,
    date: DateTime.parse(j['task_date'] as String),
    note: (j['note'] as String?) ?? '',
    updatedBy: j['updated_by'] as String?,
    updatedAt: j['updated_at'] == null
        ? null
        : DateTime.tryParse(j['updated_at'] as String)?.toLocal(),
  );
}

const _days = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
const _months = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

/// "Minggu, 14 Desember 2026"
String formatDateLong(DateTime d) =>
    '${_days[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]} ${d.year}';

/// "14 Des 2026"
String formatDateShort(DateTime d) =>
    '${d.day} ${_months[d.month - 1].substring(0, 3)} ${d.year}';

String dateOnly(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
