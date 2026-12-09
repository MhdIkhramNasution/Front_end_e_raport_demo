import 'package:flutter/material.dart';
import '../utils/constants.dart';
import '../widgets/app_widgets.dart';
import '../services/api_service.dart';
import '../models/models.dart';

class InputNilaiScreen extends StatefulWidget {
  final String? tahunAjaran;
  final String? semester;

  const InputNilaiScreen({super.key, this.tahunAjaran, this.semester});

  @override
  State<InputNilaiScreen> createState() => _InputNilaiScreenState();
}

class _InputNilaiScreenState extends State<InputNilaiScreen> {
  List<Siswa> _siswaList = [];
  List<MataPelajaran> _mapelList = [];
  MataPelajaran? _selectedMapel;
  bool _loading = true;
  int? _expandedIndex;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final results =
          await Future.wait([ApiService.getSiswa(), ApiService.getMapel()]);
      if (mounted) {
        setState(() {
          _siswaList = results[0] as List<Siswa>;
          _mapelList = results[1] as List<MataPelajaran>;
          if (_mapelList.isNotEmpty) _selectedMapel = _mapelList.first;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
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
            const Text('Input Nilai',
                style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 16)),
            Text('$ta · $sem',
                style: const TextStyle(color: Colors.white70, fontSize: 11)),
          ],
        ),
        backgroundColor: AppColors.primary,
        automaticallyImplyLeading: false,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Mapel dropdown
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.all(14),
                  child: DropdownButtonFormField<MataPelajaran>(
                    value: _selectedMapel,
                    decoration: InputDecoration(
                      labelText: 'Mata Pelajaran',
                      filled: true,
                      fillColor: AppColors.background,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide:
                              const BorderSide(color: AppColors.border)),
                      enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide:
                              const BorderSide(color: AppColors.border)),
                    ),
                    items: _mapelList
                        .map((m) =>
                            DropdownMenuItem(value: m, child: Text(m.nama)))
                        .toList(),
                    onChanged: (m) => setState(() {
                      _selectedMapel = m;
                      _expandedIndex = null;
                    }),
                  ),
                ),

                // Info bobot
                Container(
                  color: AppColors.primary.withOpacity(0.06),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 8),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline,
                          color: AppColors.primary, size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Bobot: Tugas 20% · UH 30% · UTS 20% · UAS 30%',
                          style: AppTextStyles.bodySmall
                              .copyWith(color: AppColors.primary),
                        ),
                      ),
                    ],
                  ),
                ),

                // List siswa
                Expanded(
                  child: _siswaList.isEmpty
                      ? const EmptyState(
                          icon: Icons.people_outline,
                          title: 'Belum ada siswa')
                      : ListView.separated(
                          padding: const EdgeInsets.all(14),
                          itemCount: _siswaList.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 8),
                          itemBuilder: (_, i) {
                            final s = _siswaList[i];
                            final expanded = _expandedIndex == i;
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: expanded
                                    ? [
                                        BoxShadow(
                                            color: AppColors.primary
                                                .withOpacity(0.1),
                                            blurRadius: 8)
                                      ]
                                    : [],
                              ),
                              child: Column(
                                children: [
                                  ListTile(
                                    leading: InitialsAvatar(
                                        initials: s.initials,
                                        color: s.avatarColor),
                                    title: Text(s.nama,
                                        style: AppTextStyles.heading3
                                            .copyWith(fontSize: 14)),
                                    subtitle: Text('NIS: ${s.nis}',
                                        style: AppTextStyles.bodySmall),
                                    trailing: Icon(
                                      expanded
                                          ? Icons.keyboard_arrow_up
                                          : Icons.keyboard_arrow_down,
                                      color: AppColors.primary,
                                    ),
                                    onTap: () => setState(() =>
                                        _expandedIndex =
                                            expanded ? null : i),
                                  ),
                                  if (expanded)
                                    _InputPanel(
                                      siswa: s,
                                      mapel: _selectedMapel,
                                      tahunAjaran: ta,
                                      semester: sem,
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

class _InputPanel extends StatefulWidget {
  final Siswa siswa;
  final MataPelajaran? mapel;
  final String tahunAjaran;
  final String semester;

  const _InputPanel({
    required this.siswa,
    required this.mapel,
    required this.tahunAjaran,
    required this.semester,
  });

  @override
  State<_InputPanel> createState() => _InputPanelState();
}

class _InputPanelState extends State<_InputPanel> {
  final _tugasCtrl = TextEditingController();
  final _uhCtrl = TextEditingController();
  final _utsCtrl = TextEditingController();
  final _uasCtrl = TextEditingController();
  double? _nilaiAkhir;
  String? _predikat;
  bool _loading = false;
  bool _loadingExisting = true;

  @override
  void initState() {
    super.initState();
    _loadExistingNilai();
  }

  @override
  void dispose() {
    _tugasCtrl.dispose();
    _uhCtrl.dispose();
    _utsCtrl.dispose();
    _uasCtrl.dispose();
    super.dispose();
  }

  /// Load existing nilai if any so the form is pre-filled
  Future<void> _loadExistingNilai() async {
    if (widget.mapel == null) {
      setState(() => _loadingExisting = false);
      return;
    }
    try {
      final nilaiList = await ApiService.getNilai(siswaId: widget.siswa.id);
      final existing = nilaiList
          .where((n) => n.mapelId.toString() == widget.mapel!.id.toString())
          .toList();
      if (existing.isNotEmpty && mounted) {
        final n = existing.first;
        _tugasCtrl.text = n.nilaiTugas?.toStringAsFixed(0) ?? '';
        _uhCtrl.text = n.nilaiUh?.toStringAsFixed(0) ?? '';
        _utsCtrl.text = n.nilaiUts?.toStringAsFixed(0) ?? '';
        _uasCtrl.text = n.nilaiUas?.toStringAsFixed(0) ?? '';
        setState(() {
          _nilaiAkhir = n.nilaiAkhir;
          _predikat = n.predikat;
        });
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loadingExisting = false);
    }
  }

  void _hitung() {
    final t = double.tryParse(_tugasCtrl.text) ?? 0;
    final u = double.tryParse(_uhCtrl.text) ?? 0;
    final s = double.tryParse(_utsCtrl.text) ?? 0;
    final a = double.tryParse(_uasCtrl.text) ?? 0;
    final na = (t * 0.20) + (u * 0.30) + (s * 0.20) + (a * 0.30);
    final p = na >= 90
        ? 'A'
        : na >= 80
            ? 'B'
            : na >= 70
                ? 'C'
                : 'D';
    setState(() {
      _nilaiAkhir = na;
      _predikat = p;
    });
  }

  Future<void> _simpan() async {
    if (widget.mapel == null) return;
    _hitung();
    setState(() => _loading = true);
    try {
      await ApiService.saveNilai({
        'siswa_id': widget.siswa.id,
        'mapel_id': widget.mapel!.id,
        'nilai_tugas': double.tryParse(_tugasCtrl.text),
        'nilai_uh': double.tryParse(_uhCtrl.text),
        'nilai_uts': double.tryParse(_utsCtrl.text),
        'nilai_uas': double.tryParse(_uasCtrl.text),
        'tahun_ajaran': widget.tahunAjaran,
        'semester': widget.semester,
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Nilai berhasil disimpan'),
              backgroundColor: AppColors.success),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(e.toString()),
              backgroundColor: AppColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loadingExisting) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(
            child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2))),
      );
    }
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Divider(),
          Row(
            children: [
              Expanded(child: _nilaiField('Tugas', _tugasCtrl)),
              const SizedBox(width: 8),
              Expanded(child: _nilaiField('UH', _uhCtrl)),
              const SizedBox(width: 8),
              Expanded(child: _nilaiField('UTS', _utsCtrl)),
              const SizedBox(width: 8),
              Expanded(child: _nilaiField('UAS', _uasCtrl)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _hitung,
                  icon: const Icon(Icons.calculate, size: 16),
                  label: const Text('Hitung'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primary),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _loading ? null : _simpan,
                  icon: _loading
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.save, size: 16),
                  label: const Text('Simpan'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ),
            ],
          ),
          if (_nilaiAkhir != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Nilai Akhir',
                          style: AppTextStyles.bodySmall),
                      Text(_nilaiAkhir!.toStringAsFixed(1),
                          style: AppTextStyles.heading2
                              .copyWith(color: AppColors.primary)),
                    ],
                  ),
                  PredikatBadge(predikat: _predikat!),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _nilaiField(String label, TextEditingController ctrl) {
    return TextFormField(
      controller: ctrl,
      keyboardType:
          const TextInputType.numberWithOptions(decimal: true),
      textAlign: TextAlign.center,
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: AppColors.background,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: AppColors.border)),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: AppColors.border)),
        contentPadding:
            const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      ),
    );
  }
}
