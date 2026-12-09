import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';
import '../utils/constants.dart';

class PengaturanScreen extends StatefulWidget {
  final bool isAdmin;
  const PengaturanScreen({super.key, this.isAdmin = false});

  @override
  State<PengaturanScreen> createState() => _PengaturanScreenState();
}

class _PengaturanScreenState extends State<PengaturanScreen> {
  final _formKey = GlobalKey<FormState>();
  final _tahunAjaranCtrl = TextEditingController();
  final _semesterCtrl = TextEditingController();
  final _namaSekolahCtrl = TextEditingController();
  final _alamatCtrl = TextEditingController();
  final _kepsekCtrl = TextEditingController();
  final _nipCtrl = TextEditingController();

  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    setState(() { _loading = true; _error = null; });
    try {
      // Try loading from API first
      final settings = await ApiService.getSettings();
      await AppConstants.saveSettings(settings);

      _tahunAjaranCtrl.text = settings['tahun_ajaran'] ?? AppConstants.defaultTahunAjaran;
      _semesterCtrl.text = settings['semester'] ?? AppConstants.defaultSemester;
      _namaSekolahCtrl.text = settings['school_name'] ?? AppConstants.schoolName;
      _alamatCtrl.text = settings['school_address'] ?? AppConstants.schoolAddress;
      _kepsekCtrl.text = settings['kepala_sekolah'] ?? AppConstants.defaultKepalaSekolah;
      _nipCtrl.text = settings['nip_kepsek'] ?? AppConstants.defaultNipKepsek;
    } catch (_) {
      // Fallback to SharedPreferences
      _tahunAjaranCtrl.text = await AppConstants.getTahunAjaran();
      _semesterCtrl.text = await AppConstants.getSemester();
      _namaSekolahCtrl.text = AppConstants.schoolName;
      _alamatCtrl.text = await AppConstants.getDynamicSchoolAddress();
      _kepsekCtrl.text = await AppConstants.getKepalaSekolah();
      _nipCtrl.text = await AppConstants.getNipKepsek();
    }
    setState(() { _loading = false; });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _saving = true; _error = null; });

    final newSettings = {
      'tahun_ajaran': _tahunAjaranCtrl.text.trim(),
      'semester': _semesterCtrl.text.trim(),
      'school_name': _namaSekolahCtrl.text.trim(),
      'school_address': _alamatCtrl.text.trim(),
      'kepala_sekolah': _kepsekCtrl.text.trim(),
      'nip_kepsek': _nipCtrl.text.trim(),
    };

    try {
      if (widget.isAdmin) {
        await ApiService.updateSettings(newSettings);
      }
      // Always save locally
      await AppConstants.saveSettings(newSettings);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pengaturan berhasil disimpan'), backgroundColor: Colors.green),
      );
      Navigator.pop(context, true); // return true so caller can refresh
    } catch (e) {
      setState(() { _error = e.toString(); });
    } finally {
      setState(() { _saving = false; });
    }
  }

  @override
  void dispose() {
    _tahunAjaranCtrl.dispose();
    _semesterCtrl.dispose();
    _namaSekolahCtrl.dispose();
    _alamatCtrl.dispose();
    _kepsekCtrl.dispose();
    _nipCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pengaturan'),
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // ===== Tahun Ajaran & Semester =====
                    _sectionHeader('Periode Aktif'),
                    const SizedBox(height: 8),
                    _buildField(
                      controller: _tahunAjaranCtrl,
                      label: 'Tahun Ajaran',
                      hint: '2025/2026',
                      icon: Icons.calendar_today,
                      validator: (v) => v!.isEmpty ? 'Wajib diisi' : null,
                    ),
                    const SizedBox(height: 12),
                    _buildDropdownSemester(),
                    const SizedBox(height: 20),

                    // ===== Info Sekolah (admin only) =====
                    if (widget.isAdmin) ...[
                      _sectionHeader('Informasi Sekolah'),
                      const SizedBox(height: 8),
                      _buildField(
                        controller: _namaSekolahCtrl,
                        label: 'Nama Sekolah',
                        icon: Icons.school,
                      ),
                      const SizedBox(height: 12),
                      _buildField(
                        controller: _alamatCtrl,
                        label: 'Alamat Sekolah',
                        icon: Icons.location_on,
                        maxLines: 2,
                      ),
                      const SizedBox(height: 12),
                      _buildField(
                        controller: _kepsekCtrl,
                        label: 'Nama Kepala Sekolah',
                        icon: Icons.person,
                      ),
                      const SizedBox(height: 12),
                      _buildField(
                        controller: _nipCtrl,
                        label: 'NIP Kepala Sekolah',
                        icon: Icons.badge,
                        keyboardType: TextInputType.number,
                      ),
                      const SizedBox(height: 20),
                    ],

                    if (_error != null)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.red.shade200),
                        ),
                        child: Text(_error!, style: TextStyle(color: Colors.red.shade700)),
                      ),

                    if (_error != null) const SizedBox(height: 12),

                    ElevatedButton.icon(
                      onPressed: _saving ? null : _save,
                      icon: _saving
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.save),
                      label: Text(_saving ? 'Menyimpan...' : 'Simpan Pengaturan'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1565C0),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),

                    if (!widget.isAdmin)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(
                          'Catatan: Hanya admin yang dapat mengubah informasi sekolah.\nTahun ajaran dan semester tersimpan di perangkat ini.',
                          style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                          textAlign: TextAlign.center,
                        ),
                      ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _sectionHeader(String title) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF1565C0))),
        const Divider(),
      ],
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    String? hint,
    IconData? icon,
    int maxLines = 1,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: icon != null ? Icon(icon, color: const Color(0xFF1565C0)) : null,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFF1565C0), width: 2),
        ),
      ),
    );
  }

  Widget _buildDropdownSemester() {
    return DropdownButtonFormField<String>(
      value: ['Ganjil', 'Genap'].contains(_semesterCtrl.text) ? _semesterCtrl.text : 'Ganjil',
      decoration: InputDecoration(
        labelText: 'Semester',
        prefixIcon: const Icon(Icons.school, color: Color(0xFF1565C0)),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFF1565C0), width: 2),
        ),
      ),
      items: const [
        DropdownMenuItem(value: 'Ganjil', child: Text('Ganjil')),
        DropdownMenuItem(value: 'Genap', child: Text('Genap')),
      ],
      onChanged: (v) => _semesterCtrl.text = v ?? 'Ganjil',
    );
  }
}
