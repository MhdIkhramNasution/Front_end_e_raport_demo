import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../utils/constants.dart';

class DataSiswaScreen extends StatefulWidget {
  const DataSiswaScreen({super.key});

  @override
  State<DataSiswaScreen> createState() => _DataSiswaScreenState();
}

class _DataSiswaScreenState extends State<DataSiswaScreen> {
  List<Siswa> _siswas = [];
  bool _loading = true;
  String? _error;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _loadSiswa();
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
      (s.nisn?.toLowerCase().contains(q) ?? false)
    ).toList();
  }

  void _openForm({Siswa? siswa}) async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => _FormSheet(siswa: siswa),
    );
    if (result == true) _loadSiswa();
  }

  Future<void> _delete(Siswa s) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Siswa'),
        content: Text('Hapus data ${s.nama}? Semua nilai dan narasi terkait akan ikut terhapus.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      try {
        await ApiService.deleteSiswa(s.id);
        _loadSiswa();
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal hapus: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              onChanged: (v) => setState(() => _search = v),
              decoration: InputDecoration(
                hintText: 'Cari nama atau NIS...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_error!, style: const TextStyle(color: Colors.red)),
                          const SizedBox(height: 8),
                          ElevatedButton(onPressed: _loadSiswa, child: const Text('Retry')),
                        ],
                      ))
                    : _filtered.isEmpty
                        ? Center(child: Text(_search.isEmpty ? 'Belum ada data siswa' : 'Tidak ditemukan'))
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            itemCount: _filtered.length,
                            itemBuilder: (ctx, i) {
                              final s = _filtered[i];
                              return Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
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
                                      Text('NIS: ${s.nis}${s.nisn != null ? '  ·  NISN: ${s.nisn}' : ''}'),
                                      if (s.kelas != null) Text('Kelas: ${s.kelas}', style: const TextStyle(fontSize: 12)),
                                      if (s.namaOrtu != null) Text('Orang Tua: ${s.namaOrtu}', style: const TextStyle(fontSize: 12)),
                                    ],
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.edit, color: Color(0xFF1565C0)),
                                        onPressed: () => _openForm(siswa: s),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.delete, color: Colors.red),
                                        onPressed: () => _delete(s),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Siswa'),
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
      ),
    );
  }
}

// ===== FORM SHEET =====
class _FormSheet extends StatefulWidget {
  final Siswa? siswa;
  const _FormSheet({this.siswa});

  @override
  State<_FormSheet> createState() => _FormSheetState();
}

class _FormSheetState extends State<_FormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _namaCtrl = TextEditingController();
  final _nisCtrl = TextEditingController();
  final _nisnCtrl = TextEditingController();
  final _ortuCtrl = TextEditingController();
  final _kelasCtrl = TextEditingController();
  String _jenisKelamin = 'L';
  bool _saving = false;
  String? _error;

  bool get _isEdit => widget.siswa != null;

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      _namaCtrl.text = widget.siswa!.nama;
      _nisCtrl.text = widget.siswa!.nis;
      _nisnCtrl.text = widget.siswa!.nisn ?? '';
      _ortuCtrl.text = widget.siswa!.namaOrtu ?? '';
      _kelasCtrl.text = widget.siswa!.kelas ?? '';
      _jenisKelamin = widget.siswa!.jenisKelamin ?? 'L';
    }
  }

  @override
  void dispose() {
    _namaCtrl.dispose();
    _nisCtrl.dispose();
    _nisnCtrl.dispose();
    _ortuCtrl.dispose();
    _kelasCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _saving = true; _error = null; });

    final ta = await AppConstants.getTahunAjaran();
    final sem = await AppConstants.getSemester();

    final data = {
      'nama': _namaCtrl.text.trim(),
      'nis': _nisCtrl.text.trim(),
      'nisn': _nisnCtrl.text.trim().isNotEmpty ? _nisnCtrl.text.trim() : null,
      'nama_ortu': _ortuCtrl.text.trim(),   // matches backend field
      'kelas': _kelasCtrl.text.trim(),
      'jenis_kelamin': _jenisKelamin,
      'tahun_ajaran': ta,
      'semester': sem,
    };

    try {
      if (_isEdit) {
        await ApiService.updateSiswa(widget.siswa!.id, data);
      } else {
        await ApiService.createSiswa(data);
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      setState(() { _error = e.toString(); });
    } finally {
      setState(() { _saving = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 16, right: 16, top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(_isEdit ? 'Edit Data Siswa' : 'Tambah Siswa',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
                ],
              ),
              const Divider(),
              const SizedBox(height: 8),

              _field(_namaCtrl, 'Nama Lengkap', Icons.person,
                validator: (v) => v!.isEmpty ? 'Wajib diisi' : null),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: _field(_nisCtrl, 'NIS', Icons.badge,
                  validator: (v) => v!.isEmpty ? 'Wajib diisi' : null,
                  keyboardType: TextInputType.number)),
                const SizedBox(width: 10),
                Expanded(child: _field(_nisnCtrl, 'NISN (opsional)', Icons.card_membership,
                  keyboardType: TextInputType.number)),
              ]),
              const SizedBox(height: 10),
              _field(_ortuCtrl, 'Nama Orang Tua', Icons.family_restroom),
              const SizedBox(height: 10),
              _field(_kelasCtrl, 'Kelas', Icons.class_),
              const SizedBox(height: 10),

              // Jenis Kelamin
              DropdownButtonFormField<String>(
                value: _jenisKelamin,
                decoration: InputDecoration(
                  labelText: 'Jenis Kelamin',
                  prefixIcon: const Icon(Icons.wc, color: Color(0xFF1565C0)),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                ),
                items: const [
                  DropdownMenuItem(value: 'L', child: Text('Laki-laki')),
                  DropdownMenuItem(value: 'P', child: Text('Perempuan')),
                ],
                onChanged: (v) => setState(() => _jenisKelamin = v!),
              ),
              const SizedBox(height: 12),

              if (_error != null) ...[
                Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 13)),
                const SizedBox(height: 8),
              ],

              ElevatedButton.icon(
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? const SizedBox(width: 18, height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.save),
                label: Text(_saving ? 'Menyimpan...' : (_isEdit ? 'Simpan Perubahan' : 'Tambah Siswa')),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1565C0),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController ctrl,
    String label,
    IconData icon, {
    String? Function(String?)? validator,
    TextInputType? keyboardType,
  }) {
    return TextFormField(
      controller: ctrl,
      keyboardType: keyboardType,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: const Color(0xFF1565C0)),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      ),
    );
  }
}
