import 'package:flutter/material.dart';

import '../api.dart';
import '../models.dart';
import '../theme.dart';
import '../util.dart';

/// Admin: menyetujui / menolak pendaftaran akun mahasiswa.
class ApprovalPage extends StatefulWidget {
  const ApprovalPage({super.key});
  @override
  State<ApprovalPage> createState() => _ApprovalPageState();
}

class _ApprovalPageState extends State<ApprovalPage> {
  String _filter = 'pending';
  List<Profile> _list = [];
  bool _loading = true;

  static const _filters = {
    'pending': 'Menunggu',
    'aktif': 'Disetujui',
    'ditolak': 'Ditolak',
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _snack(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(m)));
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final l = await Api.students(_filter);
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

  Future<void> _set(Profile p, String status) async {
    try {
      await Api.setStatus(p.id, status);
      _snack(status == 'aktif'
          ? '${p.nama} disetujui'
          : '${p.nama} ditolak');
      await _load();
    } catch (e) {
      _snack(errMsg(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
        child: Row(children: [
          for (final e in _filters.entries) ...[
            ChoiceChip(
              label: Text(e.value),
              selected: _filter == e.key,
              onSelected: (_) {
                _filter = e.key;
                _load();
              },
            ),
            const SizedBox(width: 8),
          ],
        ]),
      ),
      Expanded(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _load,
                child: _list.isEmpty
                    ? ListView(children: const [
                        SizedBox(height: 100),
                        Icon(Icons.how_to_reg, size: 48, color: kGreen),
                        SizedBox(height: 8),
                        Center(child: Text('Tidak ada data')),
                      ])
                    : ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          for (final p in _list)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _card(p),
                            ),
                        ],
                      ),
              ),
      ),
    ]);
  }

  Widget _card(Profile p) => Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            CircleAvatar(
              backgroundColor: kGreenLight,
              child: Text(p.nama.isEmpty ? '?' : p.nama[0].toUpperCase(),
                  style: const TextStyle(
                      color: kGreenDark, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(p.nama,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 15)),
                Text('NIM ${p.nim ?? '-'}',
                    style: const TextStyle(fontSize: 12, color: Colors.black54)),
              ]),
            ),
          ]),
          const SizedBox(height: 10),
          Wrap(spacing: 6, runSpacing: 4, children: [
            Pill(p.fakultas, kGreen, icon: Icons.account_balance),
            Pill(p.jurusan ?? '-', Colors.blueGrey, icon: Icons.school_outlined),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            if (_filter != 'ditolak')
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: kRed,
                    side: const BorderSide(color: kRed),
                  ),
                  onPressed: () => _set(p, 'ditolak'),
                  child: Text(_filter == 'aktif' ? 'Nonaktifkan' : 'Tolak'),
                ),
              ),
            if (_filter == 'pending') const SizedBox(width: 10),
            if (_filter != 'aktif')
              Expanded(
                child: FilledButton(
                  onPressed: () => _set(p, 'aktif'),
                  child: const Text('Setujui'),
                ),
              ),
          ]),
        ]),
      );
}
