import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../api.dart';
import '../models.dart';
import '../theme.dart';
import '../util.dart';

/// Pemantauan durasi parkir oleh petugas.
class SessionsPage extends StatefulWidget {
  const SessionsPage({super.key});
  @override
  State<SessionsPage> createState() => _SessionsPageState();
}

class _SessionsPageState extends State<SessionsPage> {
  List<ParkingSession> _list = [];
  bool _loading = true;
  Timer? _tick;
  RealtimeChannel? _ch;

  @override
  void initState() {
    super.initState();
    _load();
    _ch = Api.listen('staff-sessions', null, _load);
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    Api.unlisten(_ch);
    super.dispose();
  }

  void _snack(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(m)));
  }

  Future<void> _load() async {
    try {
      final l = await Api.activeSessions();
      if (!mounted) return;
      setState(() {
        _list = l;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      _snack(errMsg(e));
    }
  }

  Future<void> _act(String action, ParkingSession s) async {
    try {
      await Api.checkOut(s.id);
      _snack('${s.nama ?? 'Mahasiswa'} sudah keluar');
      await _load();
    } catch (e) {
      _snack(errMsg(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    final terlama = _list.isEmpty
        ? null
        : _list.map((e) => e.lama).reduce((a, b) => a > b ? a : b);
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(children: [
            Expanded(
              child: StatTile(
                icon: Icons.two_wheeler,
                label: 'Sedang parkir',
                value: '${_list.length}',
                color: kGreen,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: StatTile(
                icon: Icons.hourglass_bottom,
                label: 'Terlama parkir',
                value: terlama == null ? '-' : fmtDur(terlama),
                color: kGreenDark,
              ),
            ),
          ]),
          const SizedBox(height: 16),
          if (_list.isEmpty)
            const Panel(
              padding: EdgeInsets.all(32),
              child: Column(children: [
                Icon(Icons.local_parking, size: 48, color: kGreen),
                SizedBox(height: 8),
                Text('Belum ada kendaraan yang parkir'),
              ]),
            )
          else
            for (final s in _list)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _card(s),
              ),
        ],
      ),
    );
  }

  Widget _card(ParkingSession s) {
    const c = kGreen;
    return Panel(
      padding: const EdgeInsets.all(14),
      child: Row(children: [
        Container(
          width: 54,
          height: 54,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: c.withOpacity(0.12),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(s.slotKode ?? '?',
              style: TextStyle(fontWeight: FontWeight.bold, color: c)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(s.nama ?? '-',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            Text('NIM ${s.nim ?? '-'} • ${s.jurusan ?? '-'}',
                style: const TextStyle(fontSize: 12, color: Colors.black54)),
            const SizedBox(height: 6),
            Wrap(spacing: 6, runSpacing: 4, children: [
              Pill('Zona ${s.zona ?? '-'}', kGreen, icon: Icons.map_outlined),
              Pill('masuk ${fmtTime(s.waktuMasuk)}', Colors.blueGrey),
            ]),
          ]),
        ),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(fmtDur(s.lama),
              style: const TextStyle(
                  fontWeight: FontWeight.bold, fontSize: 16, color: c)),
          const Text('sudah parkir',
              style: const TextStyle(fontSize: 11, color: Colors.black54)),
          PopupMenuButton<String>(
            padding: EdgeInsets.zero,
            icon: const Icon(Icons.more_horiz),
            onSelected: (_) => _act('out', s),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'out', child: Text('Keluarkan')),
            ],
          ),
        ]),
      ]),
    );
  }
}
