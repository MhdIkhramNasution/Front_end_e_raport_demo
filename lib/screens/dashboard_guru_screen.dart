import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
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

class DashboardGuruScreen extends StatefulWidget {
  final User? user; // nullable — screen loads profile internally if null
  const DashboardGuruScreen({super.key, this.user});

  @override
  State<DashboardGuruScreen> createState() => _DashboardGuruScreenState();
}

class _DashboardGuruScreenState extends State<DashboardGuruScreen> {
  int _selectedIndex = 0;
  String _tahunAjaran = AppConstants.defaultTahunAjaran;
  String _semester = AppConstants.defaultSemester;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final ta = await AppConstants.getTahunAjaran();
    final sem = await AppConstants.getSemester();
    setState(() {
      _tahunAjaran = ta;
      _semester = sem;
    });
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
    _BerandaGuru(user: widget.user, tahunAjaran: _tahunAjaran, semester: _semester), // user may be null
    const DataSiswaScreen(),
    const DataMapelScreen(),
    InputNilaiScreen(tahunAjaran: _tahunAjaran, semester: _semester),
    NarasiScreen(tahunAjaran: _tahunAjaran, semester: _semester),
    const LaporanGuruScreen(),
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
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () async {
              final changed = await Navigator.push<bool>(
                context,
                MaterialPageRoute(builder: (_) => const PengaturanScreen(isAdmin: false)),
              );
              if (changed == true) _loadSettings();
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
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Beranda'),
          NavigationDestination(icon: Icon(Icons.people_outline), selectedIcon: Icon(Icons.people), label: 'Siswa'),
          NavigationDestination(icon: Icon(Icons.book_outlined), selectedIcon: Icon(Icons.book), label: 'Mapel'),
          NavigationDestination(icon: Icon(Icons.grade_outlined), selectedIcon: Icon(Icons.grade), label: 'Nilai'),
          NavigationDestination(icon: Icon(Icons.text_snippet_outlined), selectedIcon: Icon(Icons.text_snippet), label: 'Narasi'),
          NavigationDestination(icon: Icon(Icons.description_outlined), selectedIcon: Icon(Icons.description), label: 'Laporan'),
        ],
      ),
    );
  }

  static const _tabTitles = ['Beranda', 'Data Siswa', 'Mata Pelajaran', 'Input Nilai', 'Narasi', 'Laporan'];
}

// ===== BERANDA GURU =====
class _BerandaGuru extends StatefulWidget {
  final User? user; // nullable
  final String tahunAjaran;
  final String semester;

  const _BerandaGuru({this.user, required this.tahunAjaran, required this.semester});

  @override
  State<_BerandaGuru> createState() => _BerandaGuruState();
}

class _BerandaGuruState extends State<_BerandaGuru> {
  int _jumlahSiswa = 0;
  int _jumlahMapel = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    try {
      final siswa = await ApiService.getSiswa();
      final mapel = await ApiService.getMapel();
      setState(() {
        _jumlahSiswa = siswa.length;
        _jumlahMapel = mapel.length;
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
          // Welcome card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF1565C0), Color(0xFF1976D2)],
                begin: Alignment.topLeft, end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Selamat Datang,', style: TextStyle(color: Colors.white70, fontSize: 14)),
                Text(widget.user?.name ?? 'Guru',
                  style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Row(children: [
                  const Icon(Icons.school, color: Colors.white70, size: 14),
                  const SizedBox(width: 4),
                  Text('${AppConstants.schoolName}  ·  Guru',
                    style: const TextStyle(color: Colors.white70, fontSize: 12)),
                ]),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Stats
          Text('Tahun Ajaran ${widget.tahunAjaran} · Semester ${widget.semester}',
            style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1565C0))),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: _statCard('Total Siswa', _loading ? '-' : '$_jumlahSiswa', Icons.people, Colors.blue)),
            const SizedBox(width: 10),
            Expanded(child: _statCard('Mata Pelajaran', _loading ? '-' : '$_jumlahMapel', Icons.book, Colors.purple)),
          ]),
          const SizedBox(height: 20),

          // Role info
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.amber.shade50,
              border: Border.all(color: Colors.amber.shade200),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info, color: Colors.amber.shade700, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Hak Akses Guru', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.amber.shade800)),
                      const SizedBox(height: 4),
                      const Text('• Lihat & kelola data siswa\n• Lihat mata pelajaran & TP\n• Input dan ubah nilai siswa\n• Buat dan approve narasi capaian\n• Cetak laporan raport PDF',
                        style: TextStyle(fontSize: 13)),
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
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(children: [
        Icon(icon, color: color, size: 32),
        const SizedBox(width: 10),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color)),
          Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        ]),
      ]),
    );
  }
}
