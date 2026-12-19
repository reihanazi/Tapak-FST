import 'dart:typed_data';
import 'package:flutter/material.dart';

import '../card_builder.dart';
import '../download/download.dart';
import '../models.dart';
import '../theme.dart';
import '../util.dart';

/// Pratinjau dan unduh kartu parkir (depan & belakang) sesuai data mahasiswa.
class CardPage extends StatefulWidget {
  final Profile profile;
  const CardPage({super.key, required this.profile});
  @override
  State<CardPage> createState() => _CardPageState();
}

class _CardPageState extends State<CardPage> {
  late final Future<(Uint8List, Uint8List)> _f = _build();

  Future<(Uint8List, Uint8List)> _build() async {
    final p = widget.profile;
    final front = await CardBuilder.front(
      nama: p.nama,
      nim: p.nim ?? '-',
      fakultas: p.fakultas,
      jurusan: p.jurusan ?? '-',
      code: p.barcodeCode ?? '-',
    );
    final back = await CardBuilder.back(nim: p.nim ?? '-');
    return (front, back);
  }

  String get _base => 'kartu-tapakfst-${widget.profile.nim ?? 'mahasiswa'}';

  void _save(Uint8List bytes, String side) {
    final ok = downloadBytes(bytes, '$_base-$side.png', 'image/png');
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unduh kartu hanya tersedia di web.')));
    }
  }

  Widget _side(String title, Uint8List bytes, String side) => SizedBox(
        width: 300,
        child: Panel(
          padding: const EdgeInsets.all(14),
          child: Column(children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.memory(bytes, fit: BoxFit.contain),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _save(bytes, side),
                icon: const Icon(Icons.download),
                label: Text('Unduh $title'),
              ),
            ),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kartu Parkir')),
      body: FutureBuilder<(Uint8List, Uint8List)>(
        future: _f,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('Gagal membuat kartu: ${errMsg(snap.error!)}',
                    textAlign: TextAlign.center),
              ),
            );
          }
          final (front, back) = snap.data!;
          return ListView(padding: const EdgeInsets.all(16), children: [
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 16,
              runSpacing: 16,
              children: [
                _side('Depan', front, 'depan'),
                _side('Belakang', back, 'belakang'),
              ],
            ),
            const SizedBox(height: 20),
            Center(
              child: SizedBox(
                width: 300,
                child: FilledButton.icon(
                  onPressed: () {
                    _save(front, 'depan');
                    _save(back, 'belakang');
                  },
                  icon: const Icon(Icons.download_for_offline),
                  label: const Text('Unduh Keduanya'),
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Center(
              child: Text('Format PNG, siap dicetak.',
                  style: TextStyle(fontSize: 12, color: Colors.black54)),
            ),
          ]);
        },
      ),
    );
  }
}
