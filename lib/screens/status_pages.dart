import 'package:flutter/material.dart';

import '../api.dart';
import '../config.dart';
import '../models.dart';
import '../theme.dart';

class _StatusScaffold extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String message;
  final List<Widget> extra;
  final List<Widget> actions;
  const _StatusScaffold({
    required this.icon,
    required this.color,
    required this.title,
    required this.message,
    this.extra = const [],
    this.actions = const [],
  });

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [kGreenDark, kGreen],
            ),
          ),
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Panel(
                    padding: const EdgeInsets.all(26),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.12),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(icon, size: 46, color: color),
                      ),
                      const SizedBox(height: 16),
                      Text(title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 21, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Text(message,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.black54)),
                      ...extra,
                      const SizedBox(height: 20),
                      ...actions,
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

/// Akun mahasiswa menunggu / ditolak admin.
class PendingPage extends StatelessWidget {
  final Profile profile;
  final VoidCallback onRefresh;
  final bool rejected;
  const PendingPage({
    super.key,
    required this.profile,
    required this.onRefresh,
    this.rejected = false,
  });

  Widget _row(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
              width: 80,
              child: Text(k, style: const TextStyle(color: Colors.black54))),
          Expanded(
              child: Text(v, style: const TextStyle(fontWeight: FontWeight.w600))),
        ]),
      );

  @override
  Widget build(BuildContext context) => _StatusScaffold(
        icon: rejected ? Icons.cancel_outlined : Icons.hourglass_top,
        color: rejected ? kRed : kAmber,
        title: rejected ? 'Pendaftaran ditolak' : 'Menunggu persetujuan admin',
        message: rejected
            ? 'Data pendaftaranmu belum sesuai. Hubungi admin parkir FST.'
            : 'Akunmu sudah terdaftar. Barcode dan kartu parkir aktif setelah admin menyetujui.',
        extra: [
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: kBg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(children: [
              _row('Nama', profile.nama),
              _row('NIM', profile.nim ?? '-'),
              _row('Jurusan', profile.jurusan ?? '-'),
            ]),
          ),
        ],
        actions: [
          FilledButton.icon(
            onPressed: onRefresh,
            icon: const Icon(Icons.refresh),
            label: const Text('Cek status'),
          ),
          const SizedBox(height: 4),
          TextButton(onPressed: () => Api.logout(), child: const Text('Keluar')),
        ],
      );
}

/// Mahasiswa membuka akun dari aplikasi (bukan web).
class WebOnlyPage extends StatelessWidget {
  const WebOnlyPage({super.key});

  @override
  Widget build(BuildContext context) => _StatusScaffold(
        icon: Icons.language,
        color: kGreen,
        title: 'Akun mahasiswa lewat web',
        message:
            'Akun mahasiswa hanya bisa diakses melalui browser, tanpa perlu mengunduh aplikasi. Buka alamat berikut:',
        extra: const [
          SizedBox(height: 12),
          SelectableText(kWebUrl,
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.bold, color: kGreen)),
        ],
        actions: [
          FilledButton(onPressed: () => Api.logout(), child: const Text('Keluar')),
        ],
      );
}
