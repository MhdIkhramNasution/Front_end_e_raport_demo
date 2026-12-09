import 'package:flutter/material.dart';

// =================== AUTH ===================
class AuthResponse {
  final String token;
  final User user;

  AuthResponse({required this.token, required this.user});

  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    return AuthResponse(
      token: json['token'] ?? json['access_token'] ?? '',
      user: User.fromJson(json['user'] ?? json),
    );
  }
}

// =================== USER ===================
class User {
  final dynamic id;
  final String name;
  final String email;
  final String role;
  final dynamic siswaId; // for ortu role

  User({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.siswaId,
  });

  /// Alias for backward compatibility with screens that use `user.nama`
  String get nama => name;

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'],
      name: json['name'] ?? json['nama'] ?? '',
      email: json['email'] ?? '',
      role: json['role'] ?? 'guru',
      siswaId: json['siswa_id'],
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'role': role,
    if (siswaId != null) 'siswa_id': siswaId,
  };
}

// =================== SISWA ===================
class Siswa {
  final dynamic id;
  final String nis;
  final String? nisn;
  final String nama;
  final String? jenisKelamin;
  final String? namaOrtu;
  final String? kelas;
  final String? tahunAjaran;
  final String? semester;

  Siswa({
    required this.id,
    required this.nis,
    this.nisn,
    required this.nama,
    this.jenisKelamin,
    this.namaOrtu,
    this.kelas,
    this.tahunAjaran,
    this.semester,
  });

  factory Siswa.fromJson(Map<String, dynamic> json) {
    return Siswa(
      id: json['id'],
      nis: json['nis']?.toString() ?? '',
      nisn: json['nisn']?.toString(),
      nama: json['nama'] ?? '',
      jenisKelamin: json['jenis_kelamin']?.toString(),
      namaOrtu: json['nama_ortu']?.toString() ?? json['nama_orang_tua']?.toString(),
      kelas: json['kelas']?.toString(),
      tahunAjaran: json['tahun_ajaran']?.toString(),
      semester: json['semester']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'nis': nis,
    if (nisn != null) 'nisn': nisn,
    'nama': nama,
    if (jenisKelamin != null) 'jenis_kelamin': jenisKelamin,
    if (namaOrtu != null) 'nama_ortu': namaOrtu,
    if (kelas != null) 'kelas': kelas,
    if (tahunAjaran != null) 'tahun_ajaran': tahunAjaran,
    if (semester != null) 'semester': semester,
  };

  /// Initials for avatar — first letter of each word (max 2)
  String get initials {
    final parts = nama.trim().split(' ').where((s) => s.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  /// Deterministic avatar color based on name
  Color get avatarColor {
    const colors = [
      Color(0xFF3B4CE8),
      Color(0xFF9C27B0),
      Color(0xFF009688),
      Color(0xFFFF5722),
      Color(0xFF607D8B),
      Color(0xFFE91E63),
      Color(0xFF00BCD4),
      Color(0xFF8BC34A),
    ];
    final hash = nama.codeUnits.fold(0, (sum, c) => sum + c);
    return colors[hash % colors.length];
  }
}

// =================== MATA PELAJARAN ===================
class MataPelajaran {
  final dynamic id;
  final String kode;
  final String nama;
  final String? deskripsi; // optional long description
  final String? fase;
  final String? kelas;
  final dynamic guruId; // kept for backward compatibility with existing screens
  final List<TujuanPembelajaran> tujuanPembelajaran;

  MataPelajaran({
    required this.id,
    required this.kode,
    required this.nama,
    this.deskripsi,
    this.fase,
    this.kelas,
    this.guruId,
    this.tujuanPembelajaran = const [],
  });

  factory MataPelajaran.fromJson(Map<String, dynamic> json) {
    return MataPelajaran(
      id: json['id'],
      kode: json['kode'] ?? '',
      nama: json['nama'] ?? '',
      deskripsi: json['deskripsi']?.toString(),
      fase: json['fase']?.toString(),
      kelas: json['kelas']?.toString(),
      guruId: json['guru_id'],
      tujuanPembelajaran: (json['tujuan_pembelajaran'] as List?)
              ?.map((e) => TujuanPembelajaran.fromJson(e))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'kode': kode,
    'nama': nama,
    if (deskripsi != null) 'deskripsi': deskripsi,
    if (fase != null) 'fase': fase,
    if (kelas != null) 'kelas': kelas,
    if (guruId != null) 'guru_id': guruId,
  };
}

// =================== TUJUAN PEMBELAJARAN ===================
class TujuanPembelajaran {
  final dynamic id;
  final dynamic mapelId;
  final String kode;
  final String deskripsi;

  TujuanPembelajaran({
    required this.id,
    this.mapelId,
    required this.kode,
    required this.deskripsi,
  });

  factory TujuanPembelajaran.fromJson(Map<String, dynamic> json) {
    return TujuanPembelajaran(
      id: json['id'],
      mapelId: json['mapel_id'],
      kode: json['kode'] ?? '',
      deskripsi: json['deskripsi'] ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    if (mapelId != null) 'mapel_id': mapelId,
    'kode': kode,
    'deskripsi': deskripsi,
  };
}

// =================== NILAI ===================
class Nilai {
  final dynamic id;
  final dynamic siswaId;
  final dynamic mapelId;
  final String? mapelNama;
  final double? nilaiTugas;
  final double? nilaiUh;
  final double? nilaiUts;
  final double? nilaiUas;
  final double nilaiAkhir;
  final String predikat;
  final String tahunAjaran;
  final String semester;

  Nilai({
    required this.id,
    required this.siswaId,
    required this.mapelId,
    this.mapelNama,
    this.nilaiTugas,
    this.nilaiUh,
    this.nilaiUts,
    this.nilaiUas,
    required this.nilaiAkhir,
    required this.predikat,
    required this.tahunAjaran,
    required this.semester,
  });

  factory Nilai.fromJson(Map<String, dynamic> json) {
    return Nilai(
      id: json['id'],
      siswaId: json['siswa_id'],
      mapelId: json['mapel_id'],
      mapelNama: json['mapel']?['nama']?.toString() ?? json['mapel_nama']?.toString(),
      nilaiTugas: _parseDouble(json['nilai_tugas']),
      nilaiUh: _parseDouble(json['nilai_uh']),
      nilaiUts: _parseDouble(json['nilai_uts']),
      nilaiUas: _parseDouble(json['nilai_uas']),
      nilaiAkhir: _parseDouble(json['nilai_akhir']) ?? 0.0,
      predikat: json['predikat']?.toString() ?? 'D',
      tahunAjaran: json['tahun_ajaran']?.toString() ?? '',
      semester: json['semester']?.toString() ?? '',
    );
  }

  static double? _parseDouble(dynamic v) {
    if (v == null) return null;
    if (v is double) return v;
    if (v is int) return v.toDouble();
    return double.tryParse(v.toString());
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'siswa_id': siswaId,
    'mapel_id': mapelId,
    if (nilaiTugas != null) 'nilai_tugas': nilaiTugas,
    if (nilaiUh != null) 'nilai_uh': nilaiUh,
    if (nilaiUts != null) 'nilai_uts': nilaiUts,
    if (nilaiUas != null) 'nilai_uas': nilaiUas,
    'nilai_akhir': nilaiAkhir,
    'predikat': predikat,
    'tahun_ajaran': tahunAjaran,
    'semester': semester,
  };
}

// =================== NARASI CAPAIAN ===================
class NarasiCapaian {
  final dynamic id;
  final dynamic siswaId;
  final dynamic mapelId;
  final String? mapelNama;
  final String narasi;
  final bool isApproved;
  final bool isGenerated; // true jika dari rule-based
  final String? metode;   // 'rule_based' | 'manual'
  final String? tahunAjaran;
  final String? semester;

  NarasiCapaian({
    required this.id,
    required this.siswaId,
    required this.mapelId,
    this.mapelNama,
    required this.narasi,
    required this.isApproved,
    this.isGenerated = false,
    this.metode,
    this.tahunAjaran,
    this.semester,
  });

  factory NarasiCapaian.fromJson(Map<String, dynamic> json) {
    final isGen = json['is_generated'] == true || json['is_generated'] == 1;
    return NarasiCapaian(
      id: json['id'],
      siswaId: json['siswa_id'],
      mapelId: json['mapel_id'],
      mapelNama: json['mapel']?['nama']?.toString() ?? json['mapel_nama']?.toString(),
      narasi: json['narasi'] ?? '',
      isApproved: json['is_approved'] == true || json['is_approved'] == 1,
      isGenerated: isGen,
      metode: json['metode']?.toString() ?? (isGen ? 'rule_based' : 'manual'),
      tahunAjaran: json['tahun_ajaran']?.toString(),
      semester: json['semester']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'siswa_id': siswaId,
    'mapel_id': mapelId,
    'narasi': narasi,
    'is_approved': isApproved,
    'is_generated': isGenerated,
    if (metode != null) 'metode': metode,
    if (tahunAjaran != null) 'tahun_ajaran': tahunAjaran,
    if (semester != null) 'semester': semester,
  };
}

// =================== ATURAN PREDIKAT ===================
class AturanPredikat {
  final dynamic id;
  final String mapel;
  final String predikat;
  final String narasiTemplate;

  AturanPredikat({
    required this.id,
    required this.mapel,
    required this.predikat,
    required this.narasiTemplate,
  });

  factory AturanPredikat.fromJson(Map<String, dynamic> json) {
    return AturanPredikat(
      id: json['id'],
      mapel: json['mapel'] ?? '',
      predikat: json['predikat'] ?? '',
      narasiTemplate: json['narasi_template'] ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'mapel': mapel,
    'predikat': predikat,
    'narasi_template': narasiTemplate,
  };
}
