import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../utils/constants.dart';

/// Layar daftar Mata Pelajaran dan Tujuan Pembelajaran.
/// Guru: read-only. Admin (isAdmin=true): full CRUD untuk Mapel dan TP.
class DataMapelScreen extends StatefulWidget {
  final bool isAdmin;
  const DataMapelScreen({super.key, this.isAdmin = false});

  @override
  State<DataMapelScreen> createState() => _DataMapelScreenState();
}

class _DataMapelScreenState extends State<DataMapelScreen> {
  List<MataPelajaran> _mapelList = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadMapel();
  }

  Future<void> _loadMapel() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final list = await ApiService.getMapel();
      setState(() { _mapelList = list; });
    } catch (e) {
      setState(() { _error = e.toString(); });
    } finally {
      setState(() { _isLoading = false; });
    }
  }

  Future<void> _openMapelForm({MataPelajaran? mapel}) async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _FormMapelSheet(mapel: mapel),
    );
    if (result == true) _loadMapel();
  }

  Future<void> _deleteMapel(MataPelajaran mapel) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Mata Pelajaran'),
        content: Text('Hapus "${mapel.nama}"? Semua nilai dan tujuan pembelajaran terkait juga akan terhapus.'),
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
    if (confirm != true) return;
    try {
      await ApiService.deleteMapel(mapel.id);
      _loadMapel();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal hapus: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Mata Pelajaran',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadMapel,
            tooltip: 'Refresh',
          ),
        ],
      ),
      floatingActionButton: widget.isAdmin
          ? FloatingActionButton.extended(
              onPressed: () => _openMapelForm(),
              icon: const Icon(Icons.add),
              label: const Text('Tambah Mapel'),
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            )
          : null,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _buildError()
              : _mapelList.isEmpty
                  ? _buildEmpty()
                  : _buildList(),
    );
  }

  Widget _buildError() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 64, color: AppColors.error),
          const SizedBox(height: 16),
          Text('Gagal memuat data', style: AppTextStyles.heading3),
          const SizedBox(height: 8),
          Text(_error!, style: AppTextStyles.bodySmall, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _loadMapel,
            icon: const Icon(Icons.refresh),
            label: const Text('Coba Lagi'),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.book_outlined, size: 80,
              color: AppColors.textSecondary.withOpacity(0.4)),
          const SizedBox(height: 16),
          Text('Belum ada mata pelajaran', style: AppTextStyles.heading3),
          const SizedBox(height: 8),
          Text(
            widget.isAdmin
                ? 'Tekan tombol + untuk menambah mata pelajaran.'
                : 'Data mapel dikelola oleh Admin.',
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildList() {
    return RefreshIndicator(
      onRefresh: _loadMapel,
      child: ListView.builder(
        padding: EdgeInsets.fromLTRB(16, 16, 16, widget.isAdmin ? 100 : 16),
        itemCount: _mapelList.length,
        itemBuilder: (context, index) {
          final mapel = _mapelList[index];
          return _MapelCard(
            mapel: mapel,
            isAdmin: widget.isAdmin,
            onEdit: () => _openMapelForm(mapel: mapel),
            onDelete: () => _deleteMapel(mapel),
          );
        },
      ),
    );
  }
}

// ===================== MAPEL CARD =====================

class _MapelCard extends StatefulWidget {
  final MataPelajaran mapel;
  final bool isAdmin;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _MapelCard({
    required this.mapel,
    required this.isAdmin,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  State<_MapelCard> createState() => _MapelCardState();
}

class _MapelCardState extends State<_MapelCard> {
  List<TujuanPembelajaran> _tpList = [];
  bool _expanded = false;
  bool _loadingTp = false;

  Future<void> _loadTP() async {
    if (_tpList.isNotEmpty) return;
    setState(() { _loadingTp = true; });
    try {
      final list = await ApiService.getTP(widget.mapel.id);
      setState(() { _tpList = list; });
    } catch (_) {
    } finally {
      setState(() { _loadingTp = false; });
    }
  }

  Future<void> _reloadTP() async {
    setState(() { _loadingTp = true; });
    try {
      final list = await ApiService.getTP(widget.mapel.id);
      setState(() { _tpList = list; });
    } catch (_) {
    } finally {
      setState(() { _loadingTp = false; });
    }
  }

  Future<void> _openTPForm({TujuanPembelajaran? tp}) async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _FormTPSheet(mapelId: widget.mapel.id, tp: tp),
    );
    if (result == true) _reloadTP();
  }

  Future<void> _deleteTP(TujuanPembelajaran tp) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Tujuan Pembelajaran'),
        content: Text('Hapus TP "${tp.kode}"?'),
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
    if (confirm != true) return;
    try {
      await ApiService.deleteTP(widget.mapel.id, tp.id);
      _reloadTP();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal hapus TP: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final mapel = widget.mapel;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          onExpansionChanged: (expanded) {
            setState(() { _expanded = expanded; });
            if (expanded) _loadTP();
          },
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          leading: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child: Text(
                mapel.kode.length > 4
                    ? mapel.kode.substring(0, 4)
                    : mapel.kode,
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
          title: Text(mapel.nama, style: AppTextStyles.heading3),
          subtitle: Row(
            children: [
              if (mapel.kelas != null) ...[
                const Icon(Icons.class_, size: 12, color: AppColors.textSecondary),
                const SizedBox(width: 4),
                Text('Kelas ${mapel.kelas}', style: AppTextStyles.caption),
                const SizedBox(width: 12),
              ],
              if (mapel.fase != null) ...[
                const Icon(Icons.school, size: 12, color: AppColors.textSecondary),
                const SizedBox(width: 4),
                Text('Fase ${mapel.fase}', style: AppTextStyles.caption),
              ],
            ],
          ),
          trailing: widget.isAdmin
              ? PopupMenuButton<String>(
                  onSelected: (action) {
                    if (action == 'edit') widget.onEdit();
                    if (action == 'delete') widget.onDelete();
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Row(children: [
                      Icon(Icons.edit, size: 18, color: Colors.blue),
                      SizedBox(width: 8), Text('Edit Mapel'),
                    ])),
                    PopupMenuItem(value: 'delete', child: Row(children: [
                      Icon(Icons.delete, size: 18, color: Colors.red),
                      SizedBox(width: 8), Text('Hapus Mapel', style: TextStyle(color: Colors.red)),
                    ])),
                  ],
                )
              : null,
          children: [
            // Admin: Tambah TP button
            if (widget.isAdmin)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton.icon(
                      onPressed: () => _openTPForm(),
                      icon: const Icon(Icons.add, size: 16),
                      label: const Text('Tambah TP', style: TextStyle(fontSize: 13)),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      ),
                    ),
                  ],
                ),
              ),

            // TP List
            if (_loadingTp)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_tpList.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                child: Text(
                  widget.isAdmin
                      ? 'Belum ada tujuan pembelajaran. Tekan "Tambah TP" untuk menambah.'
                      : 'Belum ada tujuan pembelajaran.',
                  style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
                ),
              )
            else
              ..._tpList.asMap().entries.map((entry) {
                final i = entry.key;
                final tp = entry.value;
                return _TPItem(
                  index: i,
                  tp: tp,
                  isAdmin: widget.isAdmin,
                  onEdit: () => _openTPForm(tp: tp),
                  onDelete: () => _deleteTP(tp),
                );
              }),

            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

// ===================== TP ITEM =====================

class _TPItem extends StatelessWidget {
  final int index;
  final TujuanPembelajaran tp;
  final bool isAdmin;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _TPItem({
    required this.index,
    required this.tp,
    required this.isAdmin,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 2),
      leading: CircleAvatar(
        radius: 14,
        backgroundColor: AppColors.primaryLight.withOpacity(0.2),
        child: Text('${index + 1}',
            style: AppTextStyles.caption.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w700)),
      ),
      title: Text(tp.deskripsi, style: AppTextStyles.body),
      subtitle: Text(tp.kode,
          style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary)),
      trailing: isAdmin
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit, size: 18, color: Colors.blue),
                  onPressed: onEdit,
                  tooltip: 'Edit TP',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                ),
                IconButton(
                  icon: const Icon(Icons.delete, size: 18, color: Colors.red),
                  onPressed: onDelete,
                  tooltip: 'Hapus TP',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                ),
              ],
            )
          : null,
    );
  }
}

// ===================== FORM MAPEL =====================

class _FormMapelSheet extends StatefulWidget {
  final MataPelajaran? mapel; // null = create, non-null = edit

  const _FormMapelSheet({this.mapel});

  @override
  State<_FormMapelSheet> createState() => _FormMapelSheetState();
}

class _FormMapelSheetState extends State<_FormMapelSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _kodeCtrl;
  late final TextEditingController _namaCtrl;
  late final TextEditingController _kelasCtrl;
  late final TextEditingController _faseCtrl;
  bool _isSaving = false;

  bool get _isEdit => widget.mapel != null;

  @override
  void initState() {
    super.initState();
    _kodeCtrl = TextEditingController(text: widget.mapel?.kode ?? '');
    _namaCtrl = TextEditingController(text: widget.mapel?.nama ?? '');
    _kelasCtrl = TextEditingController(text: widget.mapel?.kelas ?? '');
    _faseCtrl = TextEditingController(text: widget.mapel?.fase ?? '');
  }

  @override
  void dispose() {
    _kodeCtrl.dispose();
    _namaCtrl.dispose();
    _kelasCtrl.dispose();
    _faseCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _isSaving = true; });

    final data = <String, dynamic>{
      'kode': _kodeCtrl.text.trim().toUpperCase(),
      'nama': _namaCtrl.text.trim(),
      if (_kelasCtrl.text.isNotEmpty) 'kelas': _kelasCtrl.text.trim(),
      if (_faseCtrl.text.isNotEmpty) 'fase': _faseCtrl.text.trim(),
    };

    try {
      if (_isEdit) {
        await ApiService.updateMapel(widget.mapel!.id, data);
      } else {
        await ApiService.createMapel(data);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal ${_isEdit ? "ubah" : "tambah"} mapel: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() { _isSaving = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.fromLTRB(24, 20, 24, 24 + bottom),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle
              Center(
                child: Container(
                  width: 40, height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              Text(
                _isEdit ? 'Edit Mata Pelajaran' : 'Tambah Mata Pelajaran',
                style: AppTextStyles.heading2,
              ),
              const SizedBox(height: 20),

              // Kode (required)
              TextFormField(
                controller: _kodeCtrl,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'Kode Mapel *',
                  hintText: 'Contoh: PAI, MTK, BIN',
                  prefixIcon: Icon(Icons.label_outline),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Kode wajib diisi' : null,
              ),
              const SizedBox(height: 14),

              // Nama (required)
              TextFormField(
                controller: _namaCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Nama Mata Pelajaran *',
                  hintText: 'Contoh: Pendidikan Agama Islam',
                  prefixIcon: Icon(Icons.book_outlined),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : null,
              ),
              const SizedBox(height: 14),

              // Kelas + Fase (optional, same row)
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _kelasCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Kelas',
                        hintText: '1 / 2 / 3',
                        prefixIcon: Icon(Icons.class_outlined),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _faseCtrl,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'Fase',
                        hintText: 'A / B / C',
                        prefixIcon: Icon(Icons.school_outlined),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Save button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: _isSaving
                      ? const SizedBox(height: 20, width: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : Text(_isEdit ? 'Simpan Perubahan' : 'Tambah Mapel',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ===================== FORM TP =====================

class _FormTPSheet extends StatefulWidget {
  final dynamic mapelId;
  final TujuanPembelajaran? tp; // null = create, non-null = edit

  const _FormTPSheet({required this.mapelId, this.tp});

  @override
  State<_FormTPSheet> createState() => _FormTPSheetState();
}

class _FormTPSheetState extends State<_FormTPSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _kodeCtrl;
  late final TextEditingController _deskCtrl;
  bool _isSaving = false;

  bool get _isEdit => widget.tp != null;

  @override
  void initState() {
    super.initState();
    _kodeCtrl = TextEditingController(text: widget.tp?.kode ?? '');
    _deskCtrl = TextEditingController(text: widget.tp?.deskripsi ?? '');
  }

  @override
  void dispose() {
    _kodeCtrl.dispose();
    _deskCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _isSaving = true; });

    final data = <String, dynamic>{
      'kode': _kodeCtrl.text.trim(),
      'deskripsi': _deskCtrl.text.trim(),
    };

    try {
      if (_isEdit) {
        await ApiService.updateTP(widget.mapelId, widget.tp!.id, data);
      } else {
        await ApiService.createTP(widget.mapelId, data);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal ${_isEdit ? "ubah" : "tambah"} TP: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() { _isSaving = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.fromLTRB(24, 20, 24, 24 + bottom),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle
              Center(
                child: Container(
                  width: 40, height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              Text(
                _isEdit ? 'Edit Tujuan Pembelajaran' : 'Tambah Tujuan Pembelajaran',
                style: AppTextStyles.heading2,
              ),
              const SizedBox(height: 20),

              // Kode (e.g., "1.1", "1.2")
              TextFormField(
                controller: _kodeCtrl,
                decoration: const InputDecoration(
                  labelText: 'Kode TP *',
                  hintText: 'Contoh: 1.1 / 1.2 / A.1',
                  prefixIcon: Icon(Icons.tag),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Kode wajib diisi' : null,
              ),
              const SizedBox(height: 14),

              // Deskripsi
              TextFormField(
                controller: _deskCtrl,
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Deskripsi Tujuan Pembelajaran *',
                  hintText: 'Tuliskan deskripsi tujuan pembelajaran...',
                  prefixIcon: Icon(Icons.description_outlined),
                  alignLabelWithHint: true,
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Deskripsi wajib diisi' : null,
              ),
              const SizedBox(height: 24),

              // Save button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: _isSaving
                      ? const SizedBox(height: 20, width: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : Text(_isEdit ? 'Simpan Perubahan' : 'Tambah TP',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
