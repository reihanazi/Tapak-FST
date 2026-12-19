import 'package:flutter/material.dart';

import '../api.dart';
import '../models.dart';
import 'approval_page.dart';
import 'info_page.dart';
import 'scan_page.dart';
import 'sessions_page.dart';

class StaffHome extends StatefulWidget {
  final Profile profile;
  const StaffHome({super.key, required this.profile});
  @override
  State<StaffHome> createState() => _StaffHomeState();
}

class _StaffHomeState extends State<StaffHome> {
  int _i = 0;

  PreferredSizeWidget _appBar(String title) => AppBar(
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          Text('${widget.profile.nama} • ${widget.profile.role}',
              style: const TextStyle(fontSize: 12, color: Colors.white70)),
        ]),
        actions: [
          IconButton(
            tooltip: 'Keluar akun',
            icon: const Icon(Icons.logout),
            onPressed: () => Api.logout(),
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    // Admin: hanya persetujuan akun mahasiswa.
    if (widget.profile.isAdmin) {
      return Scaffold(
        appBar: _appBar('Persetujuan Akun'),
        body: const ApprovalPage(),
      );
    }

    // Petugas lapangan: scan, sesi aktif, kelola zona & petak.
    final pages = <Widget>[
      const ScanPage(),
      const SessionsPage(),
      const InfoPage(canManageSlots: true),
    ];
    const titles = ['Scan Barcode', 'Sesi Parkir Aktif', 'Zona & Petak'];
    return Scaffold(
      appBar: _appBar(titles[_i]),
      // Halaman dibuat ulang tiap ganti tab, sehingga kamera mati saat tidak dipakai
      body: pages[_i],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _i,
        onDestinationSelected: (v) => setState(() => _i = v),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.qr_code_scanner), label: 'Scan'),
          NavigationDestination(icon: Icon(Icons.list_alt), label: 'Sesi Aktif'),
          NavigationDestination(icon: Icon(Icons.dashboard), label: 'Zona'),
        ],
      ),
    );
  }
}
