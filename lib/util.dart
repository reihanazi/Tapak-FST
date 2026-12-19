import 'package:supabase_flutter/supabase_flutter.dart';

String _two(int n) => n.toString().padLeft(2, '0');

String fmtDur(Duration d) {
  final a = d.abs();
  return '${_two(a.inHours)}:${_two(a.inMinutes % 60)}:${_two(a.inSeconds % 60)}';
}

String fmtTime(DateTime t) => '${_two(t.hour)}:${_two(t.minute)}';

const _errText = {
  'AKUN_BELUM_AKTIF': 'Akun mahasiswa ini belum disetujui admin.',
  'BARCODE_TIDAK_VALID': 'Barcode tidak valid atau belum terdaftar. Silakan scan ulang.',
  'SUDAH_PARKIR': 'Mahasiswa ini masih punya sesi parkir aktif.',
  'ZONA_PENUH': 'Zona yang dipilih penuh.',
  'PARKIR_TUTUP': 'Parkir sudah tutup. Check-in dibuka kembali besok.',
  'JUMLAH_TIDAK_VALID': 'Jumlah petak harus antara 1 sampai 200.',
  'SEMUA_PENUH': 'Semua petak parkir penuh atau petak belum dibuat admin.',
  'PERPANJANGAN_DITOLAK': 'Perpanjangan tidak diizinkan. Segera keluar dari area parkir.',
  'SESI_TIDAK_DITEMUKAN': 'Sesi parkir tidak ditemukan atau sudah selesai.',
  'TIDAK_DIIZINKAN': 'Kamu tidak punya izin untuk aksi ini.',
  'HANYA_PETUGAS': 'Hanya petugas yang bisa melakukan check-in.',
};

String _raw(Object e) => e is PostgrestException ? e.message : e.toString();

bool hasErr(Object e, String code) => _raw(e).contains(code);

String errMsg(Object e) {
  if (e is AuthException) {
    final a = e.message.toLowerCase();
    if (a.contains('already registered')) return 'Email sudah terdaftar. Silakan login.';
    if (a.contains('database error')) {
      return 'Pendaftaran gagal. NIM mungkin sudah terdaftar atau data tidak valid.';
    }
    return e.message;
  }
  final m = _raw(e);
  for (final k in _errText.keys) {
    if (m.contains(k)) return _errText[k]!;
  }
  return m;
}
