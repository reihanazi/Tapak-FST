import 'package:flutter/material.dart';

import '../api.dart';
import '../models.dart';
import '../theme.dart';
import '../util.dart';
import '../config.dart';

/// Ketersediaan zona (peta petak), kelola petak (petugas), dan jam tutup parkir.
class InfoPage extends StatefulWidget {
  final bool canManageSlots;
  const InfoPage({super.key, this.canManageSlots = false});
  @override
  State<InfoPage> createState() => _InfoPageState();
}

class _InfoPageState extends State<InfoPage> {
  late Future<(List<Map<String, dynamic>>, Map<String, int>)> _f;

  @override
  void initState() {
    super.initState();
    _f = _load();
  }

  Future<(List<Map<String, dynamic>>, Map<String, int>)> _load() async {
    final z = await Api.zoneStats();
    final s = await Api.settings();
    return (z, s);
  }

  void _reload() {
    setState(() {
      _f = _load();
    });
  }

  void _snack(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(m)));
  }

  Future<int?> _askCount(String title, String label, String okText,
      {String initial = '10'}) {
    final c = TextEditingController(text: initial);
    return showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: c,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: InputDecoration(labelText: label),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, int.tryParse(c.text)),
              child: Text(okText)),
        ],
      ),
    );
  }

  Future<void> _addSlots(Map<String, dynamic> z) async {
    final n = await _askCount(
        'Tambah petak Zona ${z['nama']}', 'Jumlah petak yang ditambah', 'Tambah');
    if (n == null || n <= 0) return;
    try {
      await Api.tambahPetak(z['id'] as int, n);
      _snack('$n petak ditambahkan ke Zona ${z['nama']}');
      _reload();
    } catch (e) {
      _snack(errMsg(e));
    }
  }

  Future<void> _removeSlots(Map<String, dynamic> z, int kosong) async {
    final n = await _askCount(
        'Kurangi petak Zona ${z['nama']}',
        'Jumlah petak yang dikurangi (maks. $kosong kosong)',
        'Kurangi',
        initial: '1');
    if (n == null || n <= 0) return;
    try {
      final done = await Api.kurangiPetak(z['id'] as int, n);
      _snack(done == n
          ? '$done petak dikurangi dari Zona ${z['nama']}'
          : 'Hanya $done petak yang bisa dikurangi (sisanya sedang terisi)');
      _reload();
    } catch (e) {
      _snack(errMsg(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _f,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) {
          return Center(child: Text(errMsg(snap.error!)));
        }
        final (zones, settings) = snap.data!;
        return RefreshIndicator(
          onRefresh: () async => _reload(),
          child: ListView(padding: const EdgeInsets.all(16), children: [
            Row(children: const [
              Icon(Icons.map_outlined, color: kGreen),
              SizedBox(width: 8),
              Text('Ketersediaan Zona',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            ]),
            const SizedBox(height: 10),
            for (var i = 0; i < zones.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _zoneCard(zones[i], i),
              ),
            const Padding(
              padding: EdgeInsets.only(bottom: 4),
              child: Text('Ketuk petak yang terisi untuk melihat siapa yang parkir.',
                  style: TextStyle(fontSize: 12, color: Colors.black54)),
            ),
            const SizedBox(height: 8),
            Row(children: const [
              Icon(Icons.schedule, color: kGreen),
              SizedBox(width: 8),
              Text('Jam Tutup Parkir',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            ]),
            const SizedBox(height: 10),
            Panel(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: kGreenLight,
                  child: Icon(Icons.lock_clock, color: kGreen),
                ),
                title: const Text('Check-in ditolak setelah jam ini'),
                subtitle: const Text(
                    'Semua sesi yang masih aktif ditutup otomatis dan petaknya dikosongkan.'),
                trailing: Text(
                    '${(settings['jam_tutup'] ?? kJamTutup).toString().padLeft(2, '0')}.00',
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 16),
          ]),
        );
      },
    );
  }

  Widget _zoneCard(Map<String, dynamic> z, int index) {
    final slots = (z['slots'] as List).cast<Map<String, dynamic>>().toList()
      ..sort((a, b) => (a['kode'] as String).compareTo(b['kode'] as String));
    final total = slots.length;
    final terisi = slots.where((s) => s['status'] == 'terisi').length;
    final sisa = total - terisi;
    final penuh = total > 0 && sisa == 0;
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: kGreenLight,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.local_parking, color: kGreen),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Zona ${z['nama']}',
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold)),
              Text('Prioritas pengisian ke-${index + 1}',
                  style: const TextStyle(fontSize: 12, color: Colors.black54)),
            ]),
          ),
          Pill(total == 0 ? 'belum ada petak' : (penuh ? 'PENUH' : 'sisa $sisa'),
              (total == 0 || penuh) ? kRed : kGreen),
        ]),
        const SizedBox(height: 14),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: total == 0 ? 0 : terisi / total,
            minHeight: 10,
            backgroundColor: kGreenLight,
            color: penuh ? kRed : kGreen,
          ),
        ),
        const SizedBox(height: 6),
        Text('Terisi $terisi dari $total petak',
            style: const TextStyle(fontSize: 12, color: Colors.black54)),
        if (total > 0) ...[
          const SizedBox(height: 12),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final s in slots) _slotBox(s, z),
          ]),
          const SizedBox(height: 8),
          Row(children: const [
            Icon(Icons.square_rounded, size: 12, color: kGreen),
            SizedBox(width: 4),
            Text('kosong', style: TextStyle(fontSize: 11)),
            SizedBox(width: 12),
            Icon(Icons.square_rounded, size: 12, color: kRed),
            SizedBox(width: 4),
            Text('terisi (ketuk untuk detail)', style: TextStyle(fontSize: 11)),
          ]),
        ],
        if (widget.canManageSlots) ...[
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [
            TextButton.icon(
              onPressed: () => _addSlots(z),
              icon: const Icon(Icons.add_circle_outline),
              label: Text(total == 0 ? 'Buat petak' : 'Tambah petak'),
            ),
            if (total > 0)
              TextButton.icon(
                onPressed: sisa > 0 ? () => _removeSlots(z, sisa) : null,
                icon: const Icon(Icons.remove_circle_outline),
                label: const Text('Kurangi petak'),
                style: TextButton.styleFrom(foregroundColor: kRed),
              ),
          ]),
        ],
      ]),
    );
  }

  /// Satu kotak petak. Kotak terisi bisa diketuk untuk melihat penghuninya.
  Widget _slotBox(Map<String, dynamic> s, Map<String, dynamic> z) {
    final terisi = s['status'] == 'terisi';
    return Tooltip(
      message: terisi ? '${s['kode']} - ketuk untuk detail' : '${s['kode']}',
      child: Material(
        color: terisi ? kRed.withOpacity(0.14) : kGreenLight,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: terisi ? () => _showOccupant(s, z) : null,
          child: Container(
            width: 44,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: terisi
                    ? kRed.withOpacity(0.5)
                    : kGreen.withOpacity(0.35),
              ),
            ),
            child: Text((s['kode'] as String).split('-').last,
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: terisi ? kRed : kGreenDark)),
          ),
        ),
      ),
    );
  }

  void _showOccupant(Map<String, dynamic> slot, Map<String, dynamic> z) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _OccupantSheet(
        kode: slot['kode'] as String,
        zona: z['nama'] as String,
        future: Api.slotOccupant(slot['id'] as int),
      ),
    );
  }
}

/// Detail penghuni sebuah petak (untuk petugas dan admin).
class _OccupantSheet extends StatelessWidget {
  final String kode;
  final String zona;
  final Future<ParkingSession?> future;
  const _OccupantSheet({
    required this.kode,
    required this.zona,
    required this.future,
  });

  Widget _row(IconData icon, String label, String value, {Color? color}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          Icon(icon, size: 20, color: kGreen),
          const SizedBox(width: 10),
          Text(label, style: const TextStyle(color: Colors.black54)),
          const Spacer(),
          Text(value,
              style: TextStyle(fontWeight: FontWeight.w600, color: color)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: FutureBuilder<ParkingSession?>(
          future: future,
          builder: (context, snap) {
            Widget body;
            if (snap.connectionState != ConnectionState.done) {
              body = const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              );
            } else if (snap.hasError) {
              body = Padding(
                padding: const EdgeInsets.all(16),
                child: Text(errMsg(snap.error!), textAlign: TextAlign.center),
              );
            } else if (snap.data == null) {
              body = const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Tidak ada sesi parkir aktif di petak ini.\n'
                  'Status petak mungkin belum diperbarui.',
                  textAlign: TextAlign.center,
                ),
              );
            } else {
              final s = snap.data!;
              final lama = DateTime.now().difference(s.waktuMasuk);
              body = Column(children: [
                Row(children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: kGreenLight,
                    child: Text(
                      (s.nama ?? '?').isEmpty ? '?' : s.nama![0].toUpperCase(),
                      style: const TextStyle(
                          color: kGreenDark,
                          fontWeight: FontWeight.bold,
                          fontSize: 18),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s.nama ?? '-',
                              style: const TextStyle(
                                  fontSize: 17, fontWeight: FontWeight.bold)),
                          Text('NIM ${s.nim ?? '-'}',
                              style: const TextStyle(
                                  fontSize: 13, color: Colors.black54)),
                        ]),
                  ),
                  Pill('aktif', kGreen),
                ]),
                const SizedBox(height: 12),
                const Divider(height: 1),
                const SizedBox(height: 6),
                _row(Icons.school_outlined, 'Jurusan', s.jurusan ?? '-'),
                _row(Icons.login, 'Masuk', fmtTime(s.waktuMasuk)),
                _row(Icons.hourglass_bottom, 'Sudah parkir', fmtDur(lama)),
                _row(Icons.schedule, 'Keluar otomatis',
                    '${kJamTutup.toString().padLeft(2, '0')}.00'),
              ]);
            }
            return Column(mainAxisSize: MainAxisSize.min, children: [
              Row(children: [
                const Icon(Icons.local_parking, color: kGreen),
                const SizedBox(width: 8),
                Text('Petak $kode',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(width: 8),
                Text('Zona $zona',
                    style: const TextStyle(color: Colors.black54)),
              ]),
              const SizedBox(height: 14),
              body,
            ]);
          },
        ),
      ),
    );
  }
}
