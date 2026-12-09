import 'package:flutter/material.dart';
import '../utils/constants.dart';
import '../widgets/app_widgets.dart';
import '../services/api_service.dart';
import '../models/models.dart';

class MapelTpScreen extends StatefulWidget {
  const MapelTpScreen({super.key});

  @override
  State<MapelTpScreen> createState() => _MapelTpScreenState();
}

class _MapelTpScreenState extends State<MapelTpScreen> {
  List<MataPelajaran> _mapelList = [];
  MataPelajaran? _selectedMapel;
  List<TujuanPembelajaran> _tpList = [];
  bool _loadingMapel = true;
  bool _loadingTp = false;

  @override
  void initState() {
    super.initState();
    _loadMapel();
  }

  Future<void> _loadMapel() async {
    setState(() => _loadingMapel = true);
    try {
      final data = await ApiService.getMapel();
      if (mounted) {
        setState(() {
          _mapelList = data;
          _loadingMapel = false;
          if (data.isNotEmpty) _selectMapel(data.first);
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingMapel = false);
    }
  }

  Future<void> _selectMapel(MataPelajaran m) async {
    setState(() {
      _selectedMapel = m;
      _loadingTp = true;
    });
    try {
      final tp = await ApiService.getTP(m.id);
      if (mounted) setState(() { _tpList = tp; _loadingTp = false; });
    } catch (_) {
      if (mounted) setState(() => _loadingTp = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const EraportAppBar(title: 'Mapel & Tujuan Pembelajaran', showBack: false),
      body: _loadingMapel
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Mapel Selector
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Pilih Mata Pelajaran', style: AppTextStyles.heading3),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 40,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: _mapelList.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 8),
                          itemBuilder: (_, i) {
                            final m = _mapelList[i];
                            final selected = _selectedMapel?.id == m.id;
                            return GestureDetector(
                              onTap: () => _selectMapel(m),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                decoration: BoxDecoration(
                                  color: selected ? AppColors.primary : Colors.white,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: selected ? AppColors.primary : AppColors.border,
                                  ),
                                ),
                                child: Text(
                                  m.kode,
                                  style: TextStyle(
                                    color: selected ? Colors.white : AppColors.textSecondary,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),

                // Mapel detail card
                if (_selectedMapel != null)
                  Container(
                    margin: const EdgeInsets.all(14),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [AppColors.primary, AppColors.primaryLight]),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.book, color: Colors.white, size: 32),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(_selectedMapel!.nama,
                                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
                              if (_selectedMapel!.deskripsi != null)
                                Text(_selectedMapel!.deskripsi!,
                                    style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 12)),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text('${_tpList.length} TP',
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                  ),

                // TP List
                Expanded(
                  child: _loadingTp
                      ? const Center(child: CircularProgressIndicator())
                      : _tpList.isEmpty
                          ? const EmptyState(
                              icon: Icons.list_alt,
                              title: 'Belum ada Tujuan Pembelajaran',
                              subtitle: 'Hubungi admin untuk menambah TP',
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(14, 0, 14, 20),
                              itemCount: _tpList.length,
                              separatorBuilder: (_, __) => const SizedBox(height: 8),
                              itemBuilder: (_, i) {
                                final tp = _tpList[i];
                                return Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border(
                                      left: BorderSide(
                                        color: AppColors.avatarColors[i % AppColors.avatarColors.length],
                                        width: 4,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        width: 32,
                                        height: 32,
                                        decoration: BoxDecoration(
                                          color: AppColors.primary.withOpacity(0.1),
                                          shape: BoxShape.circle,
                                        ),
                                        child: Center(
                                          child: Text(
                                            tp.kode.split('.').last,
                                            style: const TextStyle(
                                                color: AppColors.primary,
                                                fontWeight: FontWeight.w700,
                                                fontSize: 12),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(tp.kode,
                                                style: AppTextStyles.bodySmall.copyWith(
                                                    color: AppColors.primary,
                                                    fontWeight: FontWeight.w600)),
                                            const SizedBox(height: 2),
                                            Text(tp.deskripsi, style: AppTextStyles.body),
                                          ],
                                        ),
                                      ),
                                    ],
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
