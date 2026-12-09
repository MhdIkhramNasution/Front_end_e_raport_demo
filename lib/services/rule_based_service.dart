import '../models/models.dart';

/// Implementasi Algoritma Rule-Based untuk generate narasi Capaian Pembelajaran
/// sesuai skripsi "Implementasi Algoritma Rule-Based pada E-Rapor Di SDIT Ibnu Yunsi"
///
/// Arsitektur baru: AturanPredikat berisi (mapel: String, predikat: String,
/// narasiTemplate: String). Nilai berisi nilai_akhir dan predikat per siswa/mapel.
class RuleBasedService {
  /// Generate narasi untuk 1 siswa di 1 mapel.
  ///
  /// Algoritma:
  ///   1. Ambil nilai siswa untuk mapel ini → predikat
  ///   2. Cari aturan yang cocok (mapel.kode == aturan.mapel AND predikat == aturan.predikat)
  ///   3. Isi narasiTemplate dengan nama siswa → kembalikan teks narasi
  static String generateNarasi({
    required Siswa siswa,
    required MataPelajaran mapel,
    required List<Nilai> nilaiList,
    required List<AturanPredikat> aturanList,
  }) {
    // Cari nilai siswa untuk mapel ini
    Nilai? nilaiSiswa;
    for (final n in nilaiList) {
      if (n.siswaId.toString() == siswa.id.toString() &&
          n.mapelId.toString() == mapel.id.toString()) {
        nilaiSiswa = n;
        break;
      }
    }

    final nilaiAkhir = nilaiSiswa?.nilaiAkhir ?? 0.0;
    final predikat = nilaiSiswa?.predikat ?? tentukanPredikat(nilaiAkhir);

    // Cari aturan yang cocok: mapel kode (atau nama) + predikat
    AturanPredikat? aturan;
    for (final a in aturanList) {
      final mapelMatch = a.mapel.toLowerCase() == mapel.kode.toLowerCase() ||
          a.mapel.toLowerCase() == mapel.nama.toLowerCase();
      if (mapelMatch && a.predikat == predikat) {
        aturan = a;
        break;
      }
    }

    if (aturan != null) {
      return _fillTemplate(aturan.narasiTemplate, siswa, mapel, nilaiAkhir, predikat);
    }

    // Narasi default apabila tidak ada aturan yang cocok
    return _defaultNarasi(siswa, mapel, nilaiAkhir, predikat);
  }

  /// Isi placeholder di narasiTemplate dengan data aktual.
  /// Placeholder yang didukung: {nama_siswa}, {mapel}, {predikat}, {nilai}
  static String _fillTemplate(
    String template,
    Siswa siswa,
    MataPelajaran mapel,
    double nilai,
    String predikat,
  ) {
    return template
        .replaceAll('{nama_siswa}', siswa.nama)
        .replaceAll('{nama}', siswa.nama)
        .replaceAll('{mapel}', mapel.nama)
        .replaceAll('{predikat}', labelPredikat(predikat))
        .replaceAll('{nilai}', nilai.toStringAsFixed(0));
  }

  /// Narasi default bila aturan belum ada di database
  static String _defaultNarasi(
    Siswa siswa,
    MataPelajaran mapel,
    double nilai,
    String predikat,
  ) {
    final String keterangan;
    switch (predikat) {
      case 'A':
        keterangan = 'sangat baik dalam mata pelajaran ${mapel.nama}';
        break;
      case 'B':
        keterangan = 'baik dalam mata pelajaran ${mapel.nama}';
        break;
      case 'C':
        keterangan = 'cukup dalam mata pelajaran ${mapel.nama}';
        break;
      default:
        keterangan = 'perlu bimbingan lebih lanjut dalam mata pelajaran ${mapel.nama}';
    }
    return 'Peserta didik ${siswa.nama} $keterangan dengan nilai akhir ${nilai.toStringAsFixed(0)}.';
  }

  /// Hitung nilai akhir dari komponen nilai
  static double hitungNilaiAkhir({
    required double tugas,
    required double uh,
    required double uts,
    required double uas,
  }) {
    return (tugas * 0.20) + (uh * 0.30) + (uts * 0.20) + (uas * 0.30);
  }

  /// Tentukan predikat dari nilai akhir
  static String tentukanPredikat(double nilaiAkhir) {
    if (nilaiAkhir >= 90) return 'A';
    if (nilaiAkhir >= 80) return 'B';
    if (nilaiAkhir >= 70) return 'C';
    return 'D';
  }

  /// Label predikat
  static String labelPredikat(String predikat) {
    switch (predikat) {
      case 'A':
        return 'Sangat Baik';
      case 'B':
        return 'Baik';
      case 'C':
        return 'Cukup';
      default:
        return 'Perlu Bimbingan';
    }
  }
}
