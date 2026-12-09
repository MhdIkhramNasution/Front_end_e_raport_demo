import 'package:flutter/material.dart';
import '../utils/constants.dart';
import '../widgets/app_widgets.dart';
import '../services/api_service.dart';
import '../models/models.dart';

class NarasiScreen extends StatefulWidget {
  final String? tahunAjaran;
  final String? semester;

  const NarasiScreen({super.key, this.tahunAjaran, this.semester});

  @override
  State<NarasiScreen> createState() => _NarasiScreenState();
}

class _NarasiScreenState extends State<NarasiScreen> with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  List<Siswa> _siswaList = [];
  List<MataPelajaran> _mapelList = [];
  List<NarasiCapaian> _narasiList = [];
  Siswa? _selectedSiswa;
  MataPelajaran? _selectedMapel;
  bool _loading = true;
  bool _generating = false;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([ApiService.getSiswa(), ApiService.getMapel()]);
      final siswaList = results[0] as List<Siswa>;
      final mapelList = results[1] as List<MataPelajaran>;

      List<NarasiCapaian> narasi = [];
      if (siswaList.isNotEmpty) {
        narasi = await ApiService.getNarasi(siswaId: siswaList.first.id);
      }

      if (mounted) {
        setState(() {
          _siswaList = siswaList;
          _mapelList = mapelList;
          _narasiList = narasi;
          if (siswaList.isNotEmpty) _selectedSiswa = siswaList.first;
          if (mapelList.isNotEmpty) _selectedMapel = mapelList.first;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadNarasi() async {
    if (_selectedSiswa == null) return;
    try {
      final data = await ApiService.getNarasi(siswaId: _selectedSiswa!.id);
      if (mounted) setState(() => _narasiList = data);
    } catch (_) {}
  }

  Future<void> _generate() async {
    if (_selectedSiswa == null || _selectedMapel == null) return;
    setState(() => _generating = true);
    try {
      await ApiService.generateNarasi(_selectedSiswa!.id, _selectedMapel!.id);
      await _loadNarasi();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Narasi berhasil di-generate menggunakan Algoritma Rule-Based'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: AppColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  Future<void> _approve(NarasiCapaian n) async {
    try {
      await ApiService.approveNarasi(n.id);
      await _loadNarasi();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Narasi berhasil di-approve dan tersimpan ke database'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: AppColors.error),
        );
      }
    }
  }

  void _showEditNarasi(NarasiCapaian n) {
    final ctrl = TextEditingController(text: n.narasi);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Edit Narasi'),
        content: TextField(
          controller: ctrl,
          maxLines: 5,
          decoration: InputDecoration(
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: () async {
              Navigator.pop(context);
              try {
                await ApiService.updateNarasi(n.id, ctrl.text);
                _loadNarasi();
              } catch (_) {}
            },
            child: const Text('Simpan', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ta = widget.tahunAjaran ?? '2025/2026';
    final sem = widget.semester ?? 'Ganjil';
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Narasi Capaian',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16)),
            Text('$ta · $sem',
                style: const TextStyle(color: Colors.white70, fontSize: 11)),
          ],
        ),
        backgroundColor: AppColors.primary,
        bottom: TabBar(
          controller: _tabCtrl,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.white,
          tabs: const [
            Tab(text: 'Semua Narasi'),
            Tab(text: 'Perlu Ditinjau'),
          ],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Siswa + Mapel selector
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<Siswa>(
                          value: _selectedSiswa,
                          decoration: _dropDeco('Siswa'),
                          items: _siswaList
                              .map((s) => DropdownMenuItem(
                                  value: s,
                                  child: Text(s.nama, overflow: TextOverflow.ellipsis)))
                              .toList(),
                          onChanged: (s) async {
                            setState(() => _selectedSiswa = s);
                            await _loadNarasi();
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<MataPelajaran>(
                          value: _selectedMapel,
                          decoration: _dropDeco('Mapel'),
                          items: _mapelList
                              .map((m) => DropdownMenuItem(value: m, child: Text(m.kode)))
                              .toList(),
                          onChanged: (m) => setState(() => _selectedMapel = m),
                        ),
                      ),
                    ],
                  ),
                ),

                // Generate button
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _generating ? null : _generate,
                          icon: _generating
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2, color: Colors.white))
                              : const Icon(Icons.auto_awesome, size: 18),
                          label: Text(_generating ? 'Generating...' : 'Generate Narasi'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.success,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10)),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Info
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 14),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.info.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.info.withOpacity(0.3)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline, color: AppColors.info, size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Narasi digenerate otomatis menggunakan Algoritma Rule-Based berdasarkan predikat per Tujuan Pembelajaran. Setelah generate, klik Approve untuk menyimpan ke database.',
                          style: AppTextStyles.bodySmall.copyWith(color: AppColors.info),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // Narasi list
                Expanded(
                  child: TabBarView(
                    controller: _tabCtrl,
                    children: [
                      _buildNarasiList(_narasiList),
                      _buildNarasiList(
                          _narasiList.where((n) => !n.isApproved).toList()),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildNarasiList(List<NarasiCapaian> list) {
    if (list.isEmpty) {
      return const EmptyState(
        icon: Icons.description_outlined,
        title: 'Belum ada narasi',
        subtitle: 'Pilih siswa & mapel, lalu klik Generate Narasi',
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(14),
      itemCount: list.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        final n = list[i];
        // Find mapel name — use mapelNama first, then lookup by id
        final mapelName = n.mapelNama ??
            (_mapelList
                    .where((m) => m.id == n.mapelId)
                    .isNotEmpty
                ? _mapelList.firstWhere((m) => m.id == n.mapelId).nama
                : 'Mapel');
        final isRuleBased = n.metode == 'rule_based' || n.isGenerated;

        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: n.isApproved
                  ? AppColors.success.withOpacity(0.4)
                  : AppColors.border,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(mapelName,
                        style:
                            AppTextStyles.heading3.copyWith(fontSize: 14)),
                  ),
                  if (isRuleBased)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.psychology,
                              color: AppColors.primary, size: 12),
                          SizedBox(width: 4),
                          Text('Rule-Based',
                              style: TextStyle(
                                  color: AppColors.primary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  const SizedBox(width: 8),
                  if (n.isApproved)
                    const Icon(Icons.check_circle,
                        color: AppColors.success, size: 18)
                  else
                    const Icon(Icons.pending,
                        color: AppColors.warning, size: 18),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(n.narasi, style: AppTextStyles.body),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  if (!n.isApproved)
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _approve(n),
                        icon: const Icon(Icons.check, size: 16),
                        label: const Text('Approve'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.success,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8)),
                          padding:
                              const EdgeInsets.symmetric(vertical: 8),
                        ),
                      ),
                    ),
                  if (!n.isApproved) const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _showEditNarasi(n),
                      icon: const Icon(Icons.edit, size: 16),
                      label: const Text('Edit'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: const BorderSide(color: AppColors.primary),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8)),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  InputDecoration _dropDeco(String label) => InputDecoration(
        labelText: label,
        filled: true,
        fillColor: AppColors.background,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: AppColors.border)),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: AppColors.border)),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      );
}
