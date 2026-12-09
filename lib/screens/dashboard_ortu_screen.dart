import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../utils/constants.dart';
import 'login_screen.dart';
import 'hasil_raport_screen.dart';

class DashboardOrtuScreen extends StatefulWidget {
  final User? user; // nullable — user loaded from API internally if null
  const DashboardOrtuScreen({super.key, this.user});

  @override
  State<DashboardOrtuScreen> createState() => _DashboardOrtuScreenState();
}

class _DashboardOrtuScreenState extends State<DashboardOrtuScreen> {
  Siswa? _anak;
  List<Nilai> _nilaiList = [];
  bool _loading = true;
  String? _error;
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
    await _loadData();
  }

  Future<void> _loadData() async {
    setState(() { _loading = true; _error = null; });
    try {
      // Get siswa linked to this ortu account (via user.siswa_id or /siswa endpoint filtered)
      final siswas = await ApiService.getSiswa();

      Siswa? found;
      // If user has siswa_id, find that specific siswa
      if (widget.user?.siswaId != null) {
        try {
          found = await ApiService.getSiswaById(widget.user!.siswaId!);
        } catch (_) {}
      }
      // Fallback: first siswa (for demo / when link not set)
      found ??= siswas.isNotEmpty ? siswas.first : null;

      if (found != null) {
        final nilai = await ApiService.getNilai(
          siswaId: found.id,
          tahunAjaran: _tahunAjaran,
          semester: _semester,
        );
        setState(() { _anak = found; _nilaiList = nilai; });
      } else {
        setState(() { _error = 'Data anak tidak ditemukan. Hubungi admin sekolah.'; });
      }
    } catch (e) {
      setState(() { _error = e.toString(); });
    } finally {
      setState(() { _loading = false; });
    }
  }

  Future<void> _logout() async {
    await ApiService.logout();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  Color _predikatColor(String p) {
    switch (p) {
      case 'A': return Colors.green.shade700;
      case 'B': return Colors.blue.shade700;
      case 'C': return Colors.orange.shade700;
      default:  return Colors.red.shade700;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Portal Orang Tua'),
        backgroundColor: const Color(0xFF2E7D32),
        foregroundColor: Colors.white,
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadData, tooltip: 'Refresh'),
          IconButton(icon: const Icon(Icons.logout), onPressed: _logout, tooltip: 'Logout'),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.error_outline, color: Colors.red, size: 48),
                        const SizedBox(height: 12),
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 16),
                        ElevatedButton(onPressed: _loadData, child: const Text('Coba Lagi')),
                      ],
                    ),
                  ),
                )
              : _anak == null
                  ? const Center(child: Text('Data anak tidak tersedia'))
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // ===== Welcome & Info Anak =====
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF2E7D32), Color(0xFF388E3C)],
                                begin: Alignment.topLeft, end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Selamat Datang,', style: TextStyle(color: Colors.white70)),
                                Text(widget.user?.name ?? 'Orang Tua',
                                  style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                                const SizedBox(height: 12),
                                const Divider(color: Colors.white30),
                                const SizedBox(height: 8),
                                const Text('Data Anak', style: TextStyle(color: Colors.white70, fontSize: 12)),
                                Text(_anak!.nama,
                                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                                const SizedBox(height: 4),
                                Row(children: [
                                  const Icon(Icons.badge, color: Colors.white70, size: 14),
                                  const SizedBox(width: 4),
                                  Text('NIS: ${_anak!.nis}${_anak!.nisn != null ? ' · NISN: ${_anak!.nisn}' : ''}',
                                    style: const TextStyle(color: Colors.white70, fontSize: 12)),
                                ]),
                                if (_anak!.kelas != null) ...[
                                  const SizedBox(height: 2),
                                  Row(children: [
                                    const Icon(Icons.class_, color: Colors.white70, size: 14),
                                    const SizedBox(width: 4),
                                    Text('Kelas: ${_anak!.kelas}',
                                      style: const TextStyle(color: Colors.white70, fontSize: 12)),
                                  ]),
                                ],
                                const SizedBox(height: 2),
                                Row(children: [
                                  const Icon(Icons.calendar_month, color: Colors.white70, size: 14),
                                  const SizedBox(width: 4),
                                  Text('$_tahunAjaran · Semester $_semester',
                                    style: const TextStyle(color: Colors.white70, fontSize: 12)),
                                ]),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),

                          // ===== Ringkasan Nilai =====
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Ringkasan Nilai',
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF2E7D32))),
                              TextButton.icon(
                                onPressed: () => Navigator.push(context,
                                  MaterialPageRoute(builder: (_) => HasilRaportScreen(
                                    siswa: _anak!,
                                    tahunAjaran: _tahunAjaran,
                                    semester: _semester,
                                  ))),
                                icon: const Icon(Icons.description, size: 18),
                                label: const Text('Lihat Raport'),
                                style: TextButton.styleFrom(foregroundColor: const Color(0xFF2E7D32)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          _nilaiList.isEmpty
                              ? Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: Colors.grey.shade50,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: Colors.grey.shade200),
                                  ),
                                  child: const Center(
                                    child: Text('Belum ada data nilai untuk periode ini',
                                      style: TextStyle(color: Colors.grey)),
                                  ),
                                )
                              : Column(
                                  children: _nilaiList.map((n) => _nilaiCard(n)).toList(),
                                ),

                          const SizedBox(height: 20),

                          // ===== Lihat Raport Button =====
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: () => Navigator.push(context,
                                MaterialPageRoute(builder: (_) => HasilRaportScreen(
                                  siswa: _anak!,
                                  tahunAjaran: _tahunAjaran,
                                  semester: _semester,
                                ))),
                              icon: const Icon(Icons.picture_as_pdf),
                              label: const Text('Buka Laporan Raport Lengkap'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF2E7D32),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                            ),
                          ),

                          const SizedBox(height: 16),

                          // ===== Info =====
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.blue.shade50,
                              border: Border.all(color: Colors.blue.shade200),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(Icons.info, color: Colors.blue.shade600, size: 20),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Untuk pertanyaan seputar nilai dan laporan, silakan hubungi guru kelas atau admin sekolah.',
                                    style: TextStyle(fontSize: 13, color: Colors.blue.shade800),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
    );
  }

  Widget _nilaiCard(Nilai n) {
    final mapelNama = n.mapelNama ?? 'Mata Pelajaran';
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Text(mapelNama, style: const TextStyle(fontWeight: FontWeight.w500)),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(n.nilaiAkhir.toStringAsFixed(1),
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: _predikatColor(n.predikat).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(n.predikat,
                    style: TextStyle(
                      color: _predikatColor(n.predikat),
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    )),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
