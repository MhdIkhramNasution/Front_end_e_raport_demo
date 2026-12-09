import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import 'manajemen_tp_screen.dart';

class ManajemenMapelScreen extends StatefulWidget {
  const ManajemenMapelScreen({super.key});

  @override
  State<ManajemenMapelScreen> createState() => _ManajemenMapelScreenState();
}

class _ManajemenMapelScreenState extends State<ManajemenMapelScreen> {
  List<dynamic> _mapelList = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadMapel();
  }

  Future<void> _loadMapel() async {
    setState(() => _isLoading = true);
    try {
      final data = await ApiService.getMapel();
      setState(() {
        _mapelList = data;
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

  Future<void> _showMapelDialog({Map<String, dynamic>? mapel}) async {
    final namaCtrl = TextEditingController(text: mapel?['nama_mapel'] ?? '');
    final kelasCtrl = TextEditingController(text: mapel?['kelas'] ?? '');
    final guruCtrl = TextEditingController(text: mapel?['guru_pengampu'] ?? '');

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(mapel == null ? 'Tambah Mata Pelajaran' : 'Edit Mata Pelajaran'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
              controller: namaCtrl,
              decoration: const InputDecoration(
                labelText: 'Nama Mata Pelajaran *',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: kelasCtrl,
              decoration: const InputDecoration(
                labelText: 'Kelas (contoh: 1A)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: guruCtrl,
              decoration: const InputDecoration(
                labelText: 'Guru Pengampu',
                border: OutlineInputBorder(),
              ),
            ),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () async {
              if (namaCtrl.text.trim().isEmpty) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(content: Text('Nama mapel wajib diisi')),
                );
                return;
              }
              final data = {
                'nama_mapel': namaCtrl.text.trim(),
                'kelas': kelasCtrl.text.trim(),
                'guru_pengampu': guruCtrl.text.trim(),
              };
              try {
                if (mapel == null) {
                  await ApiService.createMapel(data);
                } else {
                  await ApiService.updateMapel(mapel['id'], data);
                }
                Navigator.pop(ctx, true);
              } catch (e) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
                );
              }
            },
            child: Text(mapel == null ? 'Tambah' : 'Simpan'),
          ),
        ],
      ),
    );
    if (result == true) {
      _loadMapel();
      _showSnack(mapel == null ? 'Mata pelajaran berhasil ditambah' : 'Mata pelajaran berhasil diperbarui');
    }
  }

  Future<void> _deleteMapel(Map<String, dynamic> mapel) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Mata Pelajaran'),
        content: Text('Hapus "${mapel['nama_mapel']}"? Semua TP terkait juga akan dihapus.'),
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
        await ApiService.deleteMapel(mapel['id']);
        _loadMapel();
        _showSnack('Mata pelajaran berhasil dihapus');
      } catch (e) {
        _showSnack('Gagal menghapus: $e', isError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manajemen Mata Pelajaran'),
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadMapel),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _mapelList.isEmpty
              ? Center(
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const Icon(Icons.book_outlined, size: 64, color: Colors.grey),
                    const SizedBox(height: 16),
                    const Text('Belum ada mata pelajaran', style: TextStyle(color: Colors.grey)),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: () => _showMapelDialog(),
                      icon: const Icon(Icons.add),
                      label: const Text('Tambah Mapel'),
                    ),
                  ]),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _mapelList.length,
                  itemBuilder: (ctx, i) {
                    final m = _mapelList[i];
                    final tpCount = (m['tujuan_pembelajaran'] as List?)?.length ?? 0;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: const Color(0xFF1565C0),
                          child: Text(
                            (m['nama_mapel'] as String?)?.isNotEmpty == true
                                ? (m['nama_mapel'] as String)[0].toUpperCase()
                                : '?',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                          ),
                        ),
                        title: Text(m['nama_mapel'] ?? '-',
                            style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if ((m['kelas'] ?? '').toString().isNotEmpty)
                              Text('Kelas: ${m['kelas']}'),
                            if ((m['guru_pengampu'] ?? '').toString().isNotEmpty)
                              Text('Guru: ${m['guru_pengampu']}'),
                            Text('$tpCount Tujuan Pembelajaran',
                                style: TextStyle(
                                    color: tpCount > 0 ? Colors.green[700] : Colors.grey)),
                          ],
                        ),
                        isThreeLine: true,
                        trailing: PopupMenuButton<String>(
                          onSelected: (val) {
                            if (val == 'edit') _showMapelDialog(mapel: m);
                            if (val == 'delete') _deleteMapel(m);
                            if (val == 'tp') {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ManajemenTPScreen(mapel: m),
                                ),
                              ).then((_) => _loadMapel());
                            }
                          },
                          itemBuilder: (_) => [
                            const PopupMenuItem(value: 'tp', child: Row(children: [
                              Icon(Icons.list_alt, size: 18), SizedBox(width: 8), Text('Kelola TP'),
                            ])),
                            const PopupMenuItem(value: 'edit', child: Row(children: [
                              Icon(Icons.edit, size: 18), SizedBox(width: 8), Text('Edit'),
                            ])),
                            const PopupMenuItem(value: 'delete', child: Row(children: [
                              Icon(Icons.delete, size: 18, color: Colors.red),
                              SizedBox(width: 8), Text('Hapus', style: TextStyle(color: Colors.red)),
                            ])),
                          ],
                        ),
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showMapelDialog(),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Mapel'),
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
      ),
    );
  }
}
