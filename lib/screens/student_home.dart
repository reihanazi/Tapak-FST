import 'dart:async';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../api.dart';
import '../models.dart';
import '../theme.dart';
import '../util.dart';
import 'card_page.dart';
import '../config.dart';

class StudentHome extends StatefulWidget {
  final Profile profile;
  const StudentHome({super.key, required this.profile});
  @override
  State<StudentHome> createState() => _StudentHomeState();
}

class _StudentHomeState extends State<StudentHome> {
  ParkingSession? _s;
  bool _loading = true;
  Timer? _tick;
  RealtimeChannel? _ch;

  @override
  void initState() {
    super.initState();
    _load();
    _ch = Api.listen('student-${widget.profile.id}', widget.profile.id, _load);
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {});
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
      final s = await Api.myActiveSession(widget.profile.id);
      if (!mounted) return;
      setState(() {
        _s = s;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      _snack(errMsg(e));
    }
  }

  Future<void> _checkout() async {
    final id = _s?.id;
    if (id == null) return;
    try {
      await Api.checkOut(id);
      _snack('Silakan menuju pintu keluar parkir. Terima kasih!');
      await _load();
    } catch (e) {
      _snack(errMsg(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.profile;
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            _header(p),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              child: Column(children: [
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_s != null) ...[
                  _sessionCard(_s!),
                  const SizedBox(height: 16),
                  _barcodeCard(p),
                  const SizedBox(height: 16),
                  _cardPromo(p),
                ] else ...[
                  _idleCard(),
                  const SizedBox(height: 16),
                  _barcodeCard(p),
                  const SizedBox(height: 16),
                  _cardPromo(p),
                  const SizedBox(height: 16),
                  _howItWorks(),
                ],
              ]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header(Profile p) => HeroHeader(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.two_wheeler, color: Colors.white70),
            const SizedBox(width: 6),
            const Text('tapakfst',
                style: TextStyle(
                    color: Colors.white70,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5)),
            const Spacer(),
            IconButton(
              tooltip: 'Keluar akun',
              icon: const Icon(Icons.logout, color: Colors.white),
              onPressed: () => Api.logout(),
            ),
          ]),
          const SizedBox(height: 8),
          const Text('Halo,', style: TextStyle(color: Colors.white70)),
          Text(p.nama,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            GlassChip('NIM ${p.nim ?? '-'}', Icons.badge_outlined),
            GlassChip(p.jurusan ?? '-', Icons.school_outlined),
          ]),
        ]),
      );

  Widget _barcodeCard(Profile p) => Panel(
        child: Column(children: [
          Row(children: const [
            Icon(Icons.qr_code_2, color: kGreen),
            SizedBox(width: 8),
            Text('Barcode Parkir',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ]),
          const SizedBox(height: 14),
          if (p.barcodeCode == null)
            const Text('Barcode belum tersedia. Hubungi admin.')
          else ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: kGreen, width: 2),
              ),
              child: QrImageView(data: p.barcodeCode!, size: 190),
            ),
            const SizedBox(height: 10),
            SelectableText(p.barcodeCode!,
                style: const TextStyle(
                    fontSize: 12, color: Colors.black54, letterSpacing: 0.5)),
            const SizedBox(height: 4),
            const Text('Tunjukkan barcode ini ke petugas parkir',
                style: TextStyle(fontSize: 12, color: Colors.black54)),
          ],
        ]),
      );

  Widget _cardPromo(Profile p) => Panel(
        child: Row(children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: kGreenLight,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.badge, color: kGreen, size: 28),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Kartu Parkir',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              Text('Lihat dan unduh kartu berisi barcode & datamu.',
                  style: TextStyle(fontSize: 12, color: Colors.black54)),
            ]),
          ),
          const SizedBox(width: 8),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: p.barcodeCode == null
                ? null
                : () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => CardPage(profile: p))),
            child: const Text('Buka'),
          ),
        ]),
      );

  Widget _idleCard() => Panel(
        gradient: const LinearGradient(colors: [kGreen, Color(0xFF2E9B5F)]),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.18),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.local_parking, color: Colors.white, size: 30),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Belum ada parkir aktif',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.bold)),
              SizedBox(height: 2),
              Text('Datang ke area parkir FST dan tunjukkan barcode ke petugas.',
                  style: TextStyle(color: Colors.white70, fontSize: 13)),
            ]),
          ),
        ]),
      );

  Widget _howItWorks() {
    final steps = [
      (Icons.qr_code_2, 'Tunjukkan barcode', 'Perlihatkan barcode di atas ke petugas.'),
      (Icons.alt_route, 'Dapat zona & petak', 'Sistem memilihkan petak kosong secara otomatis.'),
      (Icons.two_wheeler, 'Parkir di petak', 'Parkirkan motor sesuai petak yang ditunjuk.'),
      (Icons.exit_to_app, 'Keluar', 'Tekan tombol Keluar di aplikasi, atau otomatis pukul ${kJamTutup.toString().padLeft(2, '0')}.00.'),
    ];
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Cara kerja',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        for (var i = 0; i < steps.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(children: [
              CircleAvatar(
                radius: 19,
                backgroundColor: kGreenLight,
                child: Icon(steps[i].$1, size: 20, color: kGreen),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${i + 1}. ${steps[i].$2}',
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text(steps[i].$3,
                      style: const TextStyle(fontSize: 12, color: Colors.black54)),
                ]),
              ),
            ]),
          ),
      ]),
    );
  }

  Widget _sessionCard(ParkingSession s) {
    final now = DateTime.now();
    final tutup = DateTime(now.year, now.month, now.day, kJamTutup);
    final total = tutup.difference(s.waktuMasuk).inSeconds;
    final prog = total <= 0
        ? 1.0
        : (s.lama.inSeconds / total).clamp(0.0, 1.0).toDouble();
    return Panel(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [kGreenDark, kGreen],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(children: [
        Row(children: const [
          Icon(Icons.verified, color: Colors.white70, size: 18),
          SizedBox(width: 6),
          Text('Parkir aktif',
              style:
                  TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
        ]),
        const SizedBox(height: 16),
        SizedBox(
          width: 180,
          height: 180,
          child: Stack(alignment: Alignment.center, children: [
            SizedBox.expand(
              child: CircularProgressIndicator(
                value: prog,
                strokeWidth: 12,
                backgroundColor: Colors.white24,
                valueColor: const AlwaysStoppedAnimation(Colors.white),
              ),
            ),
            Column(mainAxisSize: MainAxisSize.min, children: [
              Text(fmtDur(s.lama),
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      fontWeight: FontWeight.bold)),
              const Text('sudah parkir',
                  style: TextStyle(color: Colors.white70)),
            ]),
          ]),
        ),
        const SizedBox(height: 18),
        Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8, children: [
          GlassChip('Zona ${s.zona ?? '-'}', Icons.map_outlined),
          GlassChip('Petak ${s.slotKode ?? '-'}', Icons.local_parking),
          GlassChip('Masuk ${fmtTime(s.waktuMasuk)}', Icons.login),
          GlassChip(
              'Keluar otomatis ${kJamTutup.toString().padLeft(2, '0')}.00',
              Icons.schedule),
        ]),
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: kGreenDark,
            ),
            onPressed: _checkout,
            icon: const Icon(Icons.exit_to_app),
            label: const Text('Keluar'),
          ),
        ),
      ]),
    );
  }
}
