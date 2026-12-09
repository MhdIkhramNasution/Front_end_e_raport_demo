import 'package:flutter/material.dart';
import '../../services/api_service.dart';

class ManajemenUserScreen extends StatefulWidget {
  const ManajemenUserScreen({super.key});

  @override
  State<ManajemenUserScreen> createState() => _ManajemenUserScreenState();
}

class _ManajemenUserScreenState extends State<ManajemenUserScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final Map<String, List<dynamic>> _users = {'admin': [], 'guru': [], 'ortu': []};
  final Map<String, bool> _loading = {'admin': false, 'guru': false, 'ortu': false};
  final List<String> _roles = ['admin', 'guru', 'ortu'];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        final role = _roles[_tabController.index];
        if (_users[role]!.isEmpty) _loadUsers(role);
      }
    });
    _loadUsers('admin');
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadUsers(String role) async {
    setState(() => _loading[role] = true);
    try {
      final data = await ApiService.getUsers(role: role);
      setState(() {
        _users[role] = data;
        _loading[role] = false;
      });
    } catch (e) {
      setState(() => _loading[role] = false);
      _showSnack('Gagal memuat $role: $e', isError: true);
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isError ? Colors.red : Colors.green,
    ));
  }

  Future<void> _showUserDialog({Map<String, dynamic>? user, String? defaultRole}) async {
    final namaCtrl = TextEditingController(text: user?['name'] ?? '');
    final emailCtrl = TextEditingController(text: user?['email'] ?? '');
    final passwordCtrl = TextEditingController();
    String selectedRole = user?['role'] ?? defaultRole ?? 'guru';
    bool isCreating = user == null;

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(isCreating ? 'Tambah User' : 'Edit User'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(
                controller: namaCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Nama Lengkap *', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email *', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 10),
              if (isCreating)
                TextField(
                  controller: passwordCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Password *',
                    border: OutlineInputBorder(),
                    helperText: 'Minimal 8 karakter',
                  ),
                ),
              if (isCreating) const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: selectedRole,
                decoration: const InputDecoration(labelText: 'Role *', border: OutlineInputBorder()),
                items: const [
                  DropdownMenuItem(value: 'admin', child: Text('Admin')),
                  DropdownMenuItem(value: 'guru', child: Text('Guru')),
                  DropdownMenuItem(value: 'ortu', child: Text('Orang Tua')),
                ],
                onChanged: (val) => setDialogState(() => selectedRole = val!),
              ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
            ElevatedButton(
              onPressed: () async {
                if (namaCtrl.text.trim().isEmpty || emailCtrl.text.trim().isEmpty) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                      const SnackBar(content: Text('Nama dan email wajib diisi')));
                  return;
                }
                if (isCreating && passwordCtrl.text.length < 8) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                      const SnackBar(content: Text('Password minimal 8 karakter')));
                  return;
                }
                final data = {
                  'name': namaCtrl.text.trim(),
                  'email': emailCtrl.text.trim(),
                  'role': selectedRole,
                  if (isCreating) 'password': passwordCtrl.text,
                };
                try {
                  if (isCreating) {
                    await ApiService.createUser(data);
                  } else {
                    await ApiService.updateUser(user!['id'], data);
                  }
                  Navigator.pop(ctx, true);
                } catch (e) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                      SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
                }
              },
              child: Text(isCreating ? 'Tambah' : 'Simpan'),
            ),
          ],
        ),
      ),
    );
    if (result == true) {
      final role = user?['role'] ?? defaultRole ?? 'guru';
      _loadUsers(role);
      _showSnack(isCreating ? 'User berhasil ditambah' : 'User berhasil diperbarui');
    }
  }

  Future<void> _resetPassword(Map<String, dynamic> user) async {
    final passwordCtrl = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Reset Password: ${user['name']}'),
        content: TextField(
          controller: passwordCtrl,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: 'Password Baru *',
            border: OutlineInputBorder(),
            helperText: 'Minimal 8 karakter',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () async {
              if (passwordCtrl.text.length < 8) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(content: Text('Password minimal 8 karakter')));
                return;
              }
              try {
                await ApiService.resetPasswordUser(user['id'], passwordCtrl.text);
                Navigator.pop(ctx, true);
              } catch (e) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                    SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (result == true) _showSnack('Password berhasil direset');
  }

  Future<void> _deleteUser(Map<String, dynamic> user) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus User'),
        content: Text('Hapus user "${user['name']}"? Aksi ini tidak dapat dibatalkan.'),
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
        await ApiService.deleteUser(user['id']);
        _loadUsers(user['role']);
        _showSnack('User berhasil dihapus');
      } catch (e) {
        _showSnack('Gagal menghapus: $e', isError: true);
      }
    }
  }

  Color _roleColor(String? role) {
    switch (role) {
      case 'admin': return Colors.purple;
      case 'guru': return Colors.blue;
      case 'ortu': return Colors.green;
      default: return Colors.grey;
    }
  }

  Widget _buildUserList(String role) {
    final isLoading = _loading[role] ?? false;
    final list = _users[role] ?? [];

    if (isLoading) return const Center(child: CircularProgressIndicator());
    if (list.isEmpty) {
      return Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Icon(Icons.person_outline, size: 64, color: Colors.grey),
          const SizedBox(height: 16),
          Text('Belum ada user $role', style: const TextStyle(color: Colors.grey)),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () => _showUserDialog(defaultRole: role),
            icon: const Icon(Icons.person_add),
            label: Text('Tambah $role'),
          ),
        ]),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: list.length,
      itemBuilder: (ctx, i) {
        final u = list[i];
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: _roleColor(u['role']),
              child: Text(
                (u['name'] as String?)?.isNotEmpty == true
                    ? (u['name'] as String)[0].toUpperCase()
                    : '?',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
            title: Text(u['name'] ?? '-', style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text(u['email'] ?? '-'),
            trailing: PopupMenuButton<String>(
              onSelected: (val) {
                if (val == 'edit') _showUserDialog(user: u);
                if (val == 'reset') _resetPassword(u);
                if (val == 'delete') _deleteUser(u);
              },
              itemBuilder: (_) => [
                const PopupMenuItem(value: 'edit', child: Row(children: [
                  Icon(Icons.edit, size: 18), SizedBox(width: 8), Text('Edit'),
                ])),
                const PopupMenuItem(value: 'reset', child: Row(children: [
                  Icon(Icons.lock_reset, size: 18, color: Colors.orange),
                  SizedBox(width: 8), Text('Reset Password', style: TextStyle(color: Colors.orange)),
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
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manajemen User'),
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => _loadUsers(_roles[_tabController.index]),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.white,
          tabs: const [
            Tab(text: 'Admin'),
            Tab(text: 'Guru'),
            Tab(text: 'Orang Tua'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: _roles.map((role) => _buildUserList(role)).toList(),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showUserDialog(defaultRole: _roles[_tabController.index]),
        icon: const Icon(Icons.person_add),
        label: const Text('Tambah User'),
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
      ),
    );
  }
}
