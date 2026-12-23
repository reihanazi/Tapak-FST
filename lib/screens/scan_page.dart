import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../api.dart';
import '../models.dart';
import '../theme.dart';
import '../util.dart';
import '../config.dart';

/// Petugas scan barcode mahasiswa -> validasi -> zona -> petak.
class ScanPage extends StatefulWidget {
  const ScanPage({super.key});
  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  bool _busy = false;

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_busy || capture.barcodes.isEmpty) return;
    final code = capture.barcodes.first.rawValue;
    if (code == null || code.isEmpty) return;
    _busy = true;
    await _process(code);
    await Future.delayed(const Duration(seconds: 1));
    _busy = false;
  }

  Future<void> _manual() async {
    final c = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Input kode manual'),
        content: TextField(
          controller: c,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'TAPAK-xxxxxxxx'),
          onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, c.text.trim()),
              child: const Text('Check-in')),
        ],
      ),
    );
    if (code == null || code.isEmpty || _busy) return;
    _busy = true;
    await _process(code);
    _busy = false;
  }

  Future<void> _process(String code) async {
    try {
      final s = await Api.checkIn(code);
      await _showSuccess(s);
    } catch (e) {
      await _showError(errMsg(e));
    }
  }

  Future<void> _showSuccess(ParkingSession s) async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.check_circle, color: kGreen, size: 48),
        title: const Text('Check-in berhasil'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(s.nama ?? '-',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            Text('NIM ${s.nim ?? '-'} • ${s.jurusan ?? '-'}',
                style: const TextStyle(color: Colors.black54)),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: kGreenLight,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(children: [
                const Text('Arahkan ke'),
                const SizedBox(height: 4),
                Text('Zona ${s.zona ?? '-'}',
                    style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: kGreenDark)),
                Text('Petak ${s.slotKode ?? '-'}',
                    style: const TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                        color: kGreen)),
              ]),
            ),
            const SizedBox(height: 12),
            Text('Masuk ${fmtTime(s.waktuMasuk)} • keluar otomatis ${kJamTutup.toString().padLeft(2, '0')}.00'),
          ],
        ),
        actions: [
          FilledButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('OK')),
        ],
      ),
    );
  }

  Future<void> _showError(String msg) async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.error_outline, color: kRed, size: 48),
        title: const Text('Gagal'),
        content: Text(msg, textAlign: TextAlign.center),
        actions: [
          FilledButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Scan Ulang')),
        ],
      ),
    );
  }

  /// Tampil bila kamera gagal menyala: jelaskan penyebab & beri jalan keluar.
  Widget _cameraError(MobileScannerException error) {
    final code = error.errorCode;
    final String judul;
    final String saran;
    switch (code) {
      case MobileScannerErrorCode.permissionDenied:
        judul = 'Izin kamera ditolak';
        saran = 'Buka Pengaturan HP > Aplikasi > TAPAK FST > Izin > Kamera, '
            'lalu pilih "Izinkan". Setelah itu buka ulang aplikasi.';
        break;
      case MobileScannerErrorCode.unsupported:
        judul = 'Kamera tidak didukung di perangkat ini';
        saran = 'Gunakan tombol "Input kode manual" di bawah.';
        break;
      default:
        judul = 'Kamera gagal dinyalakan';
        saran = 'Tutup aplikasi lain yang memakai kamera, lalu buka ulang '
            'aplikasi. Sementara itu, gunakan "Input kode manual".';
    }
    final detail = error.errorDetails?.message;
    return Container(
      color: Colors.black,
      alignment: Alignment.center,
      padding: const EdgeInsets.fromLTRB(28, 120, 28, 100),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.no_photography_outlined,
            color: Colors.white70, size: 56),
        const SizedBox(height: 14),
        Text(judul,
            textAlign: TextAlign.center,
            style: const TextStyle(
                color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Text(saran,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70)),
        const SizedBox(height: 14),
        Text('Kode galat: ${code.name}${detail == null ? '' : '\n$detail'}',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white38, fontSize: 12)),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(fit: StackFit.expand, children: [
      MobileScanner(
        onDetect: _onDetect,
        errorBuilder: (context, error, child) => _cameraError(error),
      ),
      Center(
        child: SizedBox(
          width: 250,
          height: 250,
          child: CustomPaint(painter: CornerPainter(Colors.white)),
        ),
      ),
      Positioned(
        top: 16,
        left: 16,
        right: 16,
        child: Panel(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(children: const [
            Icon(Icons.qr_code_scanner, color: kGreen),
            SizedBox(width: 10),
            Expanded(child: Text('Arahkan kamera ke barcode mahasiswa')),
          ]),
        ),
      ),
      Positioned(
        left: 20,
        right: 20,
        bottom: 20,
        child: FilledButton.icon(
          onPressed: _manual,
          icon: const Icon(Icons.keyboard),
          label: const Text('Input kode manual'),
        ),
      ),
    ]);
  }
}