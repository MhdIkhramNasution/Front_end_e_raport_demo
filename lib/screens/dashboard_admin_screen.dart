import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../utils/constants.dart';
import 'login_screen.dart';
import 'data_siswa_screen.dart';
import 'data_mapel_screen.dart';
import 'input_nilai_screen.dart';
import 'narasi_screen.dart';
import 'laporan_guru_screen.dart';
import 'pengaturan_screen.dart';
import 'admin/manajemen_user_screen.dart';

class DashboardAdminScreen extends StatefulWidget {
  final User? user;
  const DashboardAdminScreen({super.key, this.user});

  @override
  State<DashboardAdminScreen> createState() => _DashboardAdminScreenState();
}

class _DashboardAdminScreenState extends State<DashboardAdminScreen> {
  int _selectedIndex = 0;
  User? _user;
  String _tahunAjaran = AppConstants.defaultTahunAjaran;
  String _semester = AppConstants.defaultSemester;

  @override
  void initState() {
    super.initState();
    _user = widget.user;
    _loadInit();
  }

  Future<void> _loadInit() async {
    final ta = await AppConstants.getTahunAjaran();
    final sem = await AppConstants.getSemester();
    if (!mounted) return;
    setState(() { _tahunAjaran = ta; _semester = sem; });

    if (_user == null) {
      try {
        final u = await ApiService.getMe();
        if (mounted) setState(() { _user = u; });
      } catch (_) {}
    }
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Konfirmasi Logout'),
        content: const Text('Apakah Anda yakin ingin keluar?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await ApiService.logout();
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  List<Widget> get _pages => [
    _BerandaAdmin(user: _user, tahunAjaran: _tahunAjaran, semester: _semester),
    const DataSiswaScreen(),
    const DataMapelScreen(isAdmin: true), // Admin: full CRUD
    InputNilaiScreen(tahunAjaran: _tahunAjaran, semester: _semester),
    NarasiScreen(tahunAjaran: _tahunAjaran, semester: _semester),
    const LaporanGuruScreen(),
    const ManajemenUserScreen(),
  ];

  static const _tabTitles = [
    'Beranda Admin',
    'Data Siswa',
    'Mata Pelajaran',
    'Input Nilai',
    'Narasi',
    'Laporan',
    'Manajemen User',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_tabTitles[_selectedIndex]),
            Text('$_tahunAjaran · $_semester',
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.normal)),
          ],
        ),
        backgroundColor: const Color(0xFF1B5E20), // Admin: green header
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () async {
              final changed = await Navigator.push<bool>(
                context,
                MaterialPageRoute(builder: (_) => const PengaturanScreen(isAdmin: true)),
              );
              if (changed == true) _loadInit();
            },
            tooltip: 'Pengaturan',
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _logout,
            tooltip: 'Logout',
          ),
        ],
      ),
      body: IndexedStack(index: _selectedIndex, children: _pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (i) => setState(() => _selectedIndex = i),
        indicatorColor: const Color(0xFF1B5E20).withOpacity(0.15),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Beranda'),
          NavigationDestination(icon: Icon(Icons.people_outline), selectedIcon: Icon(Icons.people), label: 'Siswa'),
          NavigationDestination(icon: Icon(Icons.book_outlined), selectedIcon: Icon(Icons.book), label: 'Mapel'),
          NavigationDestination(icon: Icon(Icons.grade_outlined), selectedIcon: Icon(Icons.grade), label: 'Nilai'),
          NavigationDestination(icon: Icon(Icons.text_snippet_outlined), selectedIcon: Icon(Icons.text_snippet), label: 'Narasi'),
          NavigationDestination(icon: Icon(Icons.description_outlined), selectedIcon: Icon(Icons.description), label: 'Laporan'),
          NavigationDestination(icon: Icon(Icons.manage_accounts_outlined), selectedIcon: Icon(Icons.manage_accounts), label: 'Users'),
        ],
      ),
    );
  }
}

// ===== BERANDA ADMIN =====
class _BerandaAdmin extends StatefulWidget {
  final User? user;
  final String tahunAjaran;
  final String semester;

  const _BerandaAdmin({this.user, required this.tahunAjaran, required this.semester});

  @override
  State<_BerandaAdmin> createState() => _BerandaAdminState();
}

class _BerandaAdminState extends State<_BerandaAdmin> {
  int _jumlahSiswa = 0;
  int _jumlahMapel = 0;
  int _jumlahUser = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    try {
      final results = await Future.wait([
        ApiService.getSiswa(),
        ApiService.getMapel(),
        ApiService.getUsers(),
      ]);
      setState(() {
        _jumlahSiswa = (results[0] as List).length;
        _jumlahMapel = (results[1] as List).length;
        _jumlahUser  = (results[2] as List).length;
      });
    } catch (_) {}
    setState(() { _loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Welcome card — admin green gradient
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF1B5E20), Color(0xFF388E3C)],
                begin: Alignment.topLeft, end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Selamat Datang,', style: TextStyle(color: Colors.white70, fontSize: 14)),
                Text(widget.user?.name ?? 'Admin',
                    style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Row(children: [
                  const Icon(Icons.admin_panel_settings, color: Colors.white70, size: 14),
                  const SizedBox(width: 4),
                  Text('${AppConstants.schoolName}  ·  Admin',
                      style: const TextStyle(color: Colors.white70, fontSize: 12)),
                ]),
              ],
            ),
          ),
          const SizedBox(height: 20),

          Text('Tahun Ajaran ${widget.tahunAjaran} · Semester ${widget.semester}',
              style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1B5E20))),
          const SizedBox(height: 10),

          // Stats row 1
          Row(children: [
            Expanded(child: _statCard('Total Siswa', _loading ? '-' : '$_jumlahSiswa', Icons.people, Colors.blue)),
            const SizedBox(width: 10),
            Expanded(child: _statCard('Mata Pelajaran', _loading ? '-' : '$_jumlahMapel', Icons.book, Colors.purple)),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: _statCard('Total User', _loading ? '-' : '$_jumlahUser', Icons.manage_accounts, Colors.teal)),
            const SizedBox(width: 10),
            Expanded(child: _statCard('Akses', 'Admin', Icons.admin_panel_settings, const Color(0xFF1B5E20))),
          ]),
          const SizedBox(height: 20),

          // Role info
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.green.shade50,
              border: Border.all(color: Colors.green.shade200),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.admin_panel_settings, color: Colors.green.shade700, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Hak Akses Admin', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green.shade800)),
                      const SizedBox(height: 4),
                      const Text(
                        '• Kelola data siswa (tambah, ubah, hapus)\n'
                        '• Kelola mata pelajaran & tujuan pembelajaran\n'
                        '• Input dan ubah nilai siswa\n'
                        '• Kelola narasi capaian\n'
                        '• Manajemen user & link orang tua ke siswa\n'
                        '• Cetak laporan raport PDF',
                        style: TextStyle(fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statCard(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(children: [
        Icon(icon, color: color, size: 28),
        const SizedBox(width: 8),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
            Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
          ]),
        ),
      ]),
    );
  }
}
