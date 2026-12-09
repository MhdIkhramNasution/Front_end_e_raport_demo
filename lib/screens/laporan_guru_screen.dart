import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../utils/constants.dart';
import 'hasil_raport_screen.dart';

class LaporanGuruScreen extends StatefulWidget {
  const LaporanGuruScreen({super.key});

  @override
  State<LaporanGuruScreen> createState() => _LaporanGuruScreenState();
}

class _LaporanGuruScreenState extends State<LaporanGuruScreen> {
  List<Siswa> _siswas = [];
  bool _loading = true;
  String? _error;
  String _search = '';
  String _tahunAjaran = AppConstants.defaultTahunAjaran;
  String _semester = AppConstants.defaultSemester;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    _tahunAjaran = await AppConstants.getTahunAjaran();
    _semester = await AppConstants.getSemester();
    await _loadSiswa();
  }

  Future<void> _loadSiswa() async {
    setState(() { _loading = true; _error = null; });
    try {
      final list = await ApiService.getSiswa();
      setState(() { _siswas = list; });
    } catch (e) {
      setState(() { _error = e.toString(); });
    } finally {
      setState(() { _loading = false; });
    }
  }

  List<Siswa> get _filtered {
    if (_search.isEmpty) return _siswas;
    final q = _search.toLowerCase();
    return _siswas.where((s) =>
      s.nama.toLowerCase().contains(q) ||
      s.nis.toLowerCase().contains(q) ||
      (s.nisn?.toLowerCase().contains(q) ?? false) ||
      (s.kelas?.toLowerCase().contains(q) ?? false)
    ).toList();
  }

  void _openRaport(Siswa siswa) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => HasilRaportScreen(
          siswa: siswa,
          tahunAjaran: _tahunAjaran,
          semester: _semester,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Laporan Raport'),
            Text('$_tahunAjaran · $_semester',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.normal)),
          ],
        ),
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadSiswa,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: Column(
        children: [
          // Info banner
          Container(
            width: double.infinity,
            color: const Color(0xFF1565C0).withOpacity(0.08),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                const Icon(Icons.info_outline, color: Color(0xFF1565C0), size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Pilih siswa untuk melihat dan mencetak laporan raport',
                    style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),

          // Search bar
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              onChanged: (v) => setState(() => _search = v),
              decoration: InputDecoration(
                hintText: 'Cari siswa (nama, NIS, kelas)...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                filled: true,
                fillColor: Colors.grey.shade50,
              ),
            ),
          ),

          // List
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.error_outline, color: Colors.red, size: 48),
                            const SizedBox(height: 8),
                            Text(_error!, textAlign: TextAlign.center),
                            const SizedBox(height: 12),
                            ElevatedButton(onPressed: _loadSiswa, child: const Text('Coba Lagi')),
                          ],
                        ),
                      )
                    : _filtered.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.people_outline, size: 64, color: Colors.grey.shade400),
                                const SizedBox(height: 8),
                                Text(
                                  _search.isEmpty ? 'Belum ada data siswa' : 'Siswa tidak ditemukan',
                                  style: TextStyle(color: Colors.grey.shade600),
                                ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            itemCount: _filtered.length,
                            itemBuilder: (ctx, i) {
                              final s = _filtered[i];
                              return Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                                  leading: CircleAvatar(
                                    backgroundColor: const Color(0xFF1565C0),
                                    child: Text(
                                      s.nama.isNotEmpty ? s.nama[0].toUpperCase() : '?',
                                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                  title: Text(s.nama, style: const TextStyle(fontWeight: FontWeight.w600)),
                                  subtitle: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('NIS: ${s.nis}${s.nisn != null ? ' · NISN: ${s.nisn}' : ''}'),
                                      if (s.kelas != null)
                                        Text('Kelas: ${s.kelas}', style: const TextStyle(fontSize: 12)),
                                    ],
                                  ),
                                  trailing: ElevatedButton.icon(
                                    onPressed: () => _openRaport(s),
                                    icon: const Icon(Icons.description, size: 16),
                                    label: const Text('Lihat'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF1565C0),
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}
