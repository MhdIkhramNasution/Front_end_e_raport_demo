import 'package:flutter/material.dart';
import '../../services/api_service.dart';

class ManajemenTPScreen extends StatefulWidget {
  final Map<String, dynamic> mapel;
  const ManajemenTPScreen({super.key, required this.mapel});

  @override
  State<ManajemenTPScreen> createState() => _ManajemenTPScreenState();
}

class _ManajemenTPScreenState extends State<ManajemenTPScreen> {
  List<dynamic> _tpList = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTP();
  }

  Future<void> _loadTP() async {
    setState(() => _isLoading = true);
    try {
      final data = await ApiService.getTP(widget.mapel['id']);
      setState(() {
        _tpList = data;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      _showSnack('Gagal memuat TP: $e', isError: true);
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isError ? Colors.red : Colors.green,
    ));
  }

  Future<void> _showTPDialog({Map<String, dynamic>? tp}) async {
    final nomorCtrl = TextEditingController(
        text: tp != null ? tp['nomor_tp'].toString() : (_tpList.length + 1).toString());
    final deskripsiCtrl = TextEditingController(text: tp?['deskripsi'] ?? '');

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tp == null ? 'Tambah Tujuan Pembelajaran' : 'Edit Tujuan Pembelajaran'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
            controller: nomorCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Nomor TP *',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: deskripsiCtrl,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Deskripsi TP *',
              border: OutlineInputBorder(),
              alignLabelWithHint: true,
            ),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () async {
              if (deskripsiCtrl.text.trim().isEmpty || nomorCtrl.text.trim().isEmpty) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(content: Text('Nomor dan deskripsi wajib diisi')),
                );
                return;
              }
              final data = {
                'nomor_tp': int.tryParse(nomorCtrl.text.trim()) ?? 1,
                'deskripsi': deskripsiCtrl.text.trim(),
              };
              try {
                if (tp == null) {
                  await ApiService.createTP(widget.mapel['id'], data);
                } else {
                  await ApiService.updateTP(widget.mapel['id'], tp['id'], data);
                }
                Navigator.pop(ctx, true);
              } catch (e) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
                );
              }
            },
            child: Text(tp == null ? 'Tambah' : 'Simpan'),
          ),
        ],
      ),
    );
    if (result == true) {
      _loadTP();
      _showSnack(tp == null ? 'TP berhasil ditambah' : 'TP berhasil diperbarui');
    }
  }

  Future<void> _deleteTP(Map<String, dynamic> tp) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Tujuan Pembelajaran'),
        content: Text('Hapus TP ${tp['nomor_tp']}: "${tp['deskripsi']}"?'),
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
        await ApiService.deleteTP(widget.mapel['id'], tp['id']);
        _loadTP();
        _showSnack('TP berhasil dihapus');
      } catch (e) {
        _showSnack('Gagal menghapus: $e', isError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Tujuan Pembelajaran', style: TextStyle(fontSize: 16)),
            Text(widget.mapel['nama_mapel'] ?? '',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.normal)),
          ],
        ),
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadTP),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _tpList.isEmpty
              ? Center(
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const Icon(Icons.assignment_outlined, size: 64, color: Colors.grey),
                    const SizedBox(height: 16),
                    const Text('Belum ada Tujuan Pembelajaran',
                        style: TextStyle(color: Colors.grey)),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: () => _showTPDialog(),
                      icon: const Icon(Icons.add),
                      label: const Text('Tambah TP'),
                    ),
                  ]),
                )
              : ReorderableListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _tpList.length,
                  onReorder: (oldIndex, newIndex) {
                    setState(() {
                      if (newIndex > oldIndex) newIndex--;
                      final item = _tpList.removeAt(oldIndex);
                      _tpList.insert(newIndex, item);
                    });
                  },
                  itemBuilder: (ctx, i) {
                    final tp = _tpList[i];
                    return Card(
                      key: ValueKey(tp['id']),
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Colors.orange[700],
                          child: Text(
                            tp['nomor_tp'].toString(),
                            style: const TextStyle(
                                color: Colors.white, fontWeight: FontWeight.bold),
                          ),
                        ),
                        title: Text(tp['deskripsi'] ?? '-'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit, size: 20, color: Colors.blue),
                              onPressed: () => _showTPDialog(tp: tp),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, size: 20, color: Colors.red),
                              onPressed: () => _deleteTP(tp),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showTPDialog(),
        icon: const Icon(Icons.add),
        label: const Text('Tambah TP'),
        backgroundColor: Colors.orange[700],
        foregroundColor: Colors.white,
      ),
    );
  }
}
