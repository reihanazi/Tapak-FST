import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'api.dart';
import 'config.dart';
import 'models.dart';
import 'screens/login_page.dart';
import 'screens/staff_home.dart';
import 'screens/status_pages.dart';
import 'screens/student_home.dart';
import 'theme.dart';
import 'util.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
  runApp(const TapakApp());
}

class TapakApp extends StatelessWidget {
  const TapakApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'tapakfst',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const RootPage(),
      );
}

/// Memilih halaman berdasarkan status login. Otomatis berpindah saat login/logout.
class RootPage extends StatelessWidget {
  const RootPage({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Supabase.instance.client.auth;
    return StreamBuilder<AuthState>(
      stream: auth.onAuthStateChange,
      builder: (context, _) {
        final user = auth.currentUser;
        if (user == null) return const LoginPage();
        return ProfileGate(key: ValueKey(user.id));
      },
    );
  }
}

/// Memuat profil (dengan percobaan ulang) lalu membuka halaman sesuai role.
class ProfileGate extends StatefulWidget {
  const ProfileGate({super.key});
  @override
  State<ProfileGate> createState() => _ProfileGateState();
}

class _ProfileGateState extends State<ProfileGate> {
  Profile? _p;
  String? _err;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _err = null;
    });
    for (var i = 0; i < 4; i++) {
      try {
        final p = await Api.myProfile();
        if (!mounted) return;
        if (p != null) {
          setState(() {
            _p = p;
            _loading = false;
          });
          return;
        }
      } catch (e) {
        _err = errMsg(e);
      }
      await Future.delayed(const Duration(milliseconds: 600));
    }
    if (!mounted) return;
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final p = _p;
    if (p != null) {
      if (p.isStaff) return StaffHome(profile: p);
      // Mahasiswa hanya lewat web
      if (!kIsWeb) return const WebOnlyPage();
      if (p.status == 'pending') {
        return PendingPage(profile: p, onRefresh: _load);
      }
      if (p.status == 'ditolak') {
        return PendingPage(profile: p, onRefresh: _load, rejected: true);
      }
      return StudentHome(profile: p);
    }
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.person_off, size: 56, color: kGreen),
            const SizedBox(height: 12),
            Text(
              _err ?? 'Akun belum terdaftar di tabel profiles.\nHubungi admin.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: 220,
              child: FilledButton(
                  onPressed: _load, child: const Text('Coba lagi')),
            ),
            TextButton(
                onPressed: () => Api.logout(), child: const Text('Keluar')),
          ]),
        ),
      ),
    );
  }
}
