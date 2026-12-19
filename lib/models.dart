const kFakultas = 'Sains dan Teknologi';

const kJurusan = [
  'Matematika',
  'Biologi',
  'Fisika',
  'Kimia',
  'Teknik Informatika',
  'Teknik Elektro',
  'Agroteknologi',
  'Teknik Lingkungan',
];

const kHari = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat'];

class Profile {
  final String id;
  final String nama;
  final String? nim;
  final String fakultas;
  final String? jurusan;
  final String role;
  final String status; // pending | aktif | ditolak
  final String? barcodeCode;

  Profile({
    required this.id,
    required this.nama,
    required this.nim,
    required this.fakultas,
    required this.jurusan,
    required this.role,
    required this.status,
    required this.barcodeCode,
  });

  factory Profile.fromMap(Map<String, dynamic> m) {
    return Profile(
      id: m['id'] as String,
      nama: m['nama'] as String,
      nim: m['nim'] as String?,
      fakultas: (m['fakultas'] as String?) ?? kFakultas,
      jurusan: m['jurusan'] as String?,
      role: m['role'] as String,
      status: (m['status'] as String?) ?? 'aktif',
      barcodeCode: m['barcode_code'] as String?,
    );
  }

  bool get isStaff => role == 'petugas' || role == 'admin';
  bool get isAdmin => role == 'admin';

}

class ParkingSession {
  final String id;
  final String studentId;
  final DateTime waktuMasuk;
  final String? nama;
  final String? nim;
  final String? jurusan;
  final String? slotKode;
  final String? zona;

  ParkingSession({
    required this.id,
    required this.studentId,
    required this.waktuMasuk,
    this.nama,
    this.nim,
    this.jurusan,
    this.slotKode,
    this.zona,
  });

  factory ParkingSession.fromMap(Map<String, dynamic> m) {
    final st = m['student'] as Map<String, dynamic>?;
    final sl = m['slot'] as Map<String, dynamic>?;
    final zn = sl?['zone'] as Map<String, dynamic>?;
    return ParkingSession(
      id: m['id'] as String,
      studentId: m['student_id'] as String,
      waktuMasuk: DateTime.parse(m['waktu_masuk'] as String).toLocal(),
      nama: st?['nama'] as String?,
      nim: st?['nim'] as String?,
      jurusan: st?['jurusan'] as String?,
      slotKode: sl?['kode'] as String?,
      zona: zn?['nama'] as String?,
    );
  }

  /// Sudah berapa lama parkir.
  Duration get lama => DateTime.now().difference(waktuMasuk);
}
