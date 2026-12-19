import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'models.dart';

class Api {
  static SupabaseClient get _db => Supabase.instance.client;

  static const _sel =
      '*, student:profiles!parking_sessions_student_id_fkey(nama,nim,jurusan), '
      'slot:slots(kode, zone:zones(nama))';

  // ---------- Auth ----------
  static Future<void> login(String email, String password) =>
      _db.auth.signInWithPassword(email: email, password: password);

  static Future<AuthResponse> register({
    required String email,
    required String password,
    required String nama,
    required String nim,
    required String jurusan,
  }) =>
      _db.auth.signUp(
        email: email,
        password: password,
        data: {
          'nama': nama,
          'nim': nim,
          'jurusan': jurusan,
        },
      );

  static Future<void> logout() => _db.auth.signOut();

  static Future<Profile?> myProfile() async {
    final uid = _db.auth.currentUser?.id;
    if (uid == null) return null;
    final r = await _db.from('profiles').select().eq('id', uid).maybeSingle();
    return r == null ? null : Profile.fromMap(r);
  }

  // ---------- Persetujuan akun (admin) ----------
  static Future<List<Profile>> students(String status) async {
    final r = await _db
        .from('profiles')
        .select()
        .eq('role', 'mahasiswa')
        .eq('status', status)
        .order('created_at');
    return (r as List)
        .map((e) => Profile.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  static Future<void> setStatus(String id, String status) =>
      _db.from('profiles').update({'status': status}).eq('id', id);

  // ---------- Sesi parkir ----------
  static Future<ParkingSession?> myActiveSession(String uid) async {
    final r = await _db
        .from('parking_sessions')
        .select(_sel)
        .eq('student_id', uid)
        .eq('status', 'aktif')
        .maybeSingle();
    return r == null ? null : ParkingSession.fromMap(r);
  }

  /// Siapa yang sedang parkir di petak ini (null jika tidak ada sesi aktif).
  static Future<ParkingSession?> slotOccupant(int slotId) async {
    final r = await _db
        .from('parking_sessions')
        .select(_sel)
        .eq('slot_id', slotId)
        .eq('status', 'aktif')
        .maybeSingle();
    return r == null ? null : ParkingSession.fromMap(r);
  }

  static Future<List<ParkingSession>> activeSessions() async {
    final r = await _db
        .from('parking_sessions')
        .select(_sel)
        .eq('status', 'aktif')
        .order('waktu_masuk', ascending: false);
    return (r as List)
        .map((e) => ParkingSession.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  /// Check-in oleh petugas. [zoneId] opsional: dipakai untuk zona alternatif.
  static Future<ParkingSession> checkIn(String barcode, {int? zoneId}) async {
    final r = await _db.rpc('check_in', params: {
      'p_barcode': barcode,
      if (zoneId != null) 'p_zone_id': zoneId,
    });
    final id = (r as Map)['id'] as String;
    final full =
        await _db.from('parking_sessions').select(_sel).eq('id', id).single();
    return ParkingSession.fromMap(full);
  }

  static Future<void> checkOut(String sessionId) =>
      _db.rpc('check_out', params: {'p_session': sessionId});

  static Future<List<Map<String, dynamic>>> zonaTersedia() async {
    final r = await _db.rpc('zona_tersedia');
    return List<Map<String, dynamic>>.from(r as List);
  }

  // ---------- Zona & pengaturan ----------
  static Future<List<Map<String, dynamic>>> zoneStats() async {
    final r = await _db
        .from('zones')
        .select('id,nama,kapasitas,slots(id,kode,status)')
        .eq('slots.aktif', true) // petak yang sudah dikurangi tidak ditampilkan
        .order('id');
    return List<Map<String, dynamic>>.from(r as List);
  }

  /// Petugas: menambah petak di sebuah zona (kode dibuat otomatis oleh database).
  static Future<void> tambahPetak(int zoneId, int jumlah) async {
    await _db.rpc('tambah_petak', params: {
      'p_zone_id': zoneId,
      'p_jumlah': jumlah,
    });
  }

  /// Petugas: mengurangi petak. Hanya petak KOSONG dengan nomor terbesar yang
  /// dikurangi. Mengembalikan jumlah petak yang benar-benar berhasil dikurangi.
  static Future<int> kurangiPetak(int zoneId, int jumlah) async {
    final r = await _db.rpc('kurangi_petak', params: {
      'p_zone_id': zoneId,
      'p_jumlah': jumlah,
    });
    return (r as num).toInt();
  }

  static Future<Map<String, int>> settings() async {
    final r = await _db.from('settings').select();
    return {
      for (final x in r as List)
        x['key'] as String: (x['value'] as num).toInt(),
    };
  }

  static Future<void> updateSetting(String key, int value) =>
      _db.from('settings').update({'value': value}).eq('key', key);

  // ---------- Realtime ----------
  static RealtimeChannel listen(String name, String? studentId, VoidCallback onChange) {
    return _db
        .channel(name)
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'parking_sessions',
          filter: studentId == null
              ? null
              : PostgresChangeFilter(
                  type: PostgresChangeFilterType.eq,
                  column: 'student_id',
                  value: studentId,
                ),
          callback: (_) => onChange(),
        )
        .subscribe();
  }

  static Future<void> unlisten(RealtimeChannel? ch) async {
    if (ch != null) await _db.removeChannel(ch);
  }
}
