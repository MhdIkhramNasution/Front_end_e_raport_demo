import 'package:flutter/material.dart';
import '../../services/api_service.dart';

class AturanPredikatScreen extends StatefulWidget {
  const AturanPredikatScreen({super.key});

  @override
  State<AturanPredikatScreen> createState() => _AturanPredikatScreenState();
}

class _AturanPredikatScreenState extends State<AturanPredikatScreen> {
  List<dynamic> _list = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    try {
      final data = await ApiService.getAturanPredikat();
      setState(() {
        _list = data;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      _showSnack('Gagal memuat data: $e', isError: true);
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isError ? Colors.red : Colors.green,
    ));
  }

  Future<void> _resetDefault() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset ke Default'),
        content: const Text(
            'Reset aturan predikat ke default?\n\nA: 90-100 (Sangat Baik)\nB: 75-89 (Baik)\nC: 60-74 (Cukup)\nD: 0-59 (Perlu Bimbingan)\n\nSemua aturan yang ada akan dihapus.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      try {
        await ApiService.resetAturanPredikatDefault();
        _load();
        _showSnack('Aturan predikat direset ke default');
      } catch (e) {
        _showSnack('Gagal reset: $e', isError: true);
      }
    }
  }

  Future<void> _showDialog({Map<String, dynamic>? item}) async {
    final predikatCtrl = TextEditingController(text: item?['predikat'] ?? '');
    final minCtrl = TextEditingController(text: item?['nilai_min']?.toString() ?? '');
    final maxCtrl = TextEditingController(text: item?['nilai_max']?.toString() ?? '');
    final deskripsiCtrl = TextEditingController(text: item?['deskripsi'] ?? '');

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(item == null ? 'Tambah Predikat' : 'Edit Predikat'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
              controller: predikatCtrl,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(labelText: 'Predikat *', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                child: TextField(
                  controller: minCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Nilai Min *', border: OutlineInputBorder()),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: maxCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Nilai Max *', border: OutlineInputBorder()),
                ),
              ),
            ]),
            const SizedBox(height: 10),
            TextField(
              controller: deskripsiCtrl,
              decoration: const InputDecoration(labelText: 'Deskripsi', border: OutlineInputBorder()),
            ),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () async {
              if (predikatCtrl.text.trim().isEmpty ||
                  minCtrl.text.trim().isEmpty ||
                  maxCtrl.text.trim().isEmpty) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(content: Text('Predikat, min, dan max wajib diisi')));
                return;
              }
              final data = {
                'predikat': predikatCtrl.text.trim().toUpperCase(),
                'nilai_min': int.tryParse(minCtrl.text.trim()) ?? 0,
                'nilai_max': int.tryParse(maxCtrl.text.trim()) ?? 100,
                'deskripsi': deskripsiCtrl.text.trim(),
              };
              try {
                if (item == null) {
                  await ApiService.createAturanPredikat(data);
                } else {
                  await ApiService.updateAturanPredikat(item['id'], data);
                }
                Navigator.pop(ctx, true);
              } catch (e) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                    SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
              }
            },
            child: Text(item == null ? 'Tambah' : 'Simpan'),
          ),
        ],
      ),
    );
    if (result == true) {
      _load();
      _showSnack(item == null ? 'Predikat berhasil ditambah' : 'Predikat berhasil diperbarui');
    }
  }

  Future<void> _delete(Map<String, dynamic> item) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Predikat'),
        content: Text('Hapus predikat "${item['predikat']}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      try {
        await ApiService.deleteAturanPredikat(item['id']);
        _load();
        _showSnack('Predikat berhasil dihapus');
      } catch (e) {
        _showSnack('Gagal menghapus: $e', isError: true);
      }
    }
  }

  Color _predikatColor(String? predikat) {
    switch (predikat?.toUpperCase()) {
      case 'A': return Colors.green;
      case 'B': return Colors.blue;
      case 'C': return Colors.orange;
      case 'D': return Colors.red;
      default: return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Aturan Predikat'),
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.restore),
            tooltip: 'Reset Default',
            onPressed: _resetDefault,
          ),
          IconButton(icon: const Icon(Icons.refresh), onPressed: _load),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Container(
                  margin: const EdgeInsets.all(12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue[50],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.blue[200]!),
                  ),
                  child: Row(children: [
                    Icon(Icons.info_outline, color: Colors.blue[700], size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Aturan predikat digunakan untuk menentukan huruf mutu berdasarkan nilai numerik.',
                        style: TextStyle(color: Colors.blue[700], fontSize: 13),
                      ),
                    ),
                  ]),
                ),
                Expanded(
                  child: _list.isEmpty
                      ? Center(
                          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                            const Icon(Icons.grade_outlined, size: 64, color: Colors.grey),
                            const SizedBox(height: 16),
                            const Text('Belum ada aturan predikat', style: TextStyle(color: Colors.grey)),
                            const SizedBox(height: 16),
                            ElevatedButton.icon(
                              onPressed: _resetDefault,
                              icon: const Icon(Icons.restore),
                              label: const Text('Gunakan Default'),
                            ),
                          ]),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          itemCount: _list.length,
                          itemBuilder: (ctx, i) {
                            final item = _list[i];
                            return Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: _predikatColor(item['predikat']),
                                  child: Text(
                                    item['predikat'] ?? '?',
                                    style: const TextStyle(
                                        color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
                                  ),
                                ),
                                title: Text(item['deskripsi'] ?? item['predikat'] ?? '-',
                                    style: const TextStyle(fontWeight: FontWeight.bold)),
                                subtitle: Text(
                                    'Rentang nilai: ${item['nilai_min']} – ${item['nilai_max']}'),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.edit, size: 20, color: Colors.blue),
                                      onPressed: () => _showDialog(item: item),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete, size: 20, color: Colors.red),
                                      onPressed: () => _delete(item),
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
        onPressed: () => _showDialog(),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Predikat'),
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
      ),
    );
  }
}
