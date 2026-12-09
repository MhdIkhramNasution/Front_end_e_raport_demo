import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../utils/constants.dart';

class RaportItem {
  final String mapelNama;
  final double nilaiAkhir;
  final String predikat;
  final String narasi;

  const RaportItem({
    required this.mapelNama,
    required this.nilaiAkhir,
    required this.predikat,
    required this.narasi,
  });
}

class HasilRaportScreen extends StatefulWidget {
  final Siswa siswa;
  final String tahunAjaran;
  final String semester;

  const HasilRaportScreen({
    super.key,
    required this.siswa,
    required this.tahunAjaran,
    required this.semester,
  });

  @override
  State<HasilRaportScreen> createState() => _HasilRaportScreenState();
}

class _HasilRaportScreenState extends State<HasilRaportScreen> {
  List<RaportItem> _raportItems = [];
  bool _loading = true;
  bool _generating = false;
  String? _error;

  String _kepalaSekolah = AppConstants.defaultKepalaSekolah;
  String _nipKepsek = AppConstants.defaultNipKepsek;
  String _schoolAddress = AppConstants.schoolAddress;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() { _loading = true; _error = null; });
    try {
      _kepalaSekolah = await AppConstants.getKepalaSekolah();
      _nipKepsek = await AppConstants.getNipKepsek();
      _schoolAddress = await AppConstants.getDynamicSchoolAddress();

      final mapels = await ApiService.getMapel();
      final nilaiList = await ApiService.getNilai(
        siswaId: widget.siswa.id,
        tahunAjaran: widget.tahunAjaran,
        semester: widget.semester,
      );
      final narasiList = await ApiService.getNarasi(siswaId: widget.siswa.id);

      final items = <RaportItem>[];
      for (final mapel in mapels) {
        final nilai = nilaiList.firstWhere(
          (n) => n.mapelId == mapel.id,
          orElse: () => Nilai(
            id: 0, siswaId: widget.siswa.id, mapelId: mapel.id ?? 0,
            nilaiAkhir: 0.0, predikat: 'D',
            tahunAjaran: widget.tahunAjaran, semester: widget.semester,
          ),
        );
        final narasi = narasiList.firstWhere(
          (n) => n.mapelId == mapel.id,
          orElse: () => NarasiCapaian(
            id: 0, siswaId: widget.siswa.id, mapelId: mapel.id ?? 0,
            narasi: 'Belum ada narasi untuk mapel ini.',
            isApproved: false,
          ),
        );
        items.add(RaportItem(
          mapelNama: mapel.nama,
          nilaiAkhir: nilai.nilaiAkhir,
          predikat: nilai.predikat,
          narasi: narasi.narasi,
        ));
      }

      setState(() { _raportItems = items; });
    } catch (e) {
      setState(() { _error = e.toString(); });
    } finally {
      setState(() { _loading = false; });
    }
  }

  Future<void> _cetakRaport() async {
    if (_raportItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Belum ada data nilai untuk dicetak')),
      );
      return;
    }

    setState(() { _generating = true; });

    try {
      final pdf = pw.Document();
      final font = await PdfGoogleFonts.notoSansRegular();
      final fontBold = await PdfGoogleFonts.notoSansBold();

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(32),
          build: (pw.Context ctx) => [
            // ===== HEADER =====
            pw.Center(
              child: pw.Column(children: [
                pw.Text(
                  'LAPORAN HASIL BELAJAR PESERTA DIDIK',
                  style: pw.TextStyle(font: fontBold, fontSize: 14),
                  textAlign: pw.TextAlign.center,
                ),
                pw.Text(
                  AppConstants.schoolName.toUpperCase(),
                  style: pw.TextStyle(font: fontBold, fontSize: 13),
                  textAlign: pw.TextAlign.center,
                ),
                pw.Text(
                  _schoolAddress,
                  style: pw.TextStyle(font: font, fontSize: 10),
                  textAlign: pw.TextAlign.center,
                ),
              ]),
            ),
            pw.SizedBox(height: 4),
            pw.Divider(thickness: 2),
            pw.SizedBox(height: 8),

            // ===== INFO SISWA =====
            pw.Table(
              columnWidths: {
                0: const pw.FixedColumnWidth(120),
                1: const pw.FixedColumnWidth(10),
                2: const pw.FlexColumnWidth(),
              },
              children: [
                _infoRow('Nama', widget.siswa.nama, font, fontBold),
                _infoRow('NIS', widget.siswa.nis, font, fontBold),
                _infoRow('NISN', widget.siswa.nisn ?? '-', font, fontBold),
                _infoRow('Kelas', widget.siswa.kelas ?? '-', font, fontBold),
                _infoRow('Tahun Ajaran', widget.tahunAjaran, font, fontBold),
                _infoRow('Semester', widget.semester, font, fontBold),
              ],
            ),
            pw.SizedBox(height: 12),
            pw.Divider(),
            pw.SizedBox(height: 8),

            // ===== TABEL NILAI =====
            pw.Text('A. NILAI AKADEMIK',
              style: pw.TextStyle(font: fontBold, fontSize: 11)),
            pw.SizedBox(height: 6),
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
              columnWidths: {
                0: const pw.FixedColumnWidth(28),
                1: const pw.FlexColumnWidth(3),
                2: const pw.FixedColumnWidth(60),
                3: const pw.FixedColumnWidth(50),
              },
              children: [
                // Header
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.blue800),
                  children: [
                    _cell('No', fontBold, isHeader: true),
                    _cell('Mata Pelajaran', fontBold, isHeader: true),
                    _cell('Nilai Akhir', fontBold, isHeader: true),
                    _cell('Predikat', fontBold, isHeader: true),
                  ],
                ),
                // Data rows
                for (int i = 0; i < _raportItems.length; i++)
                  pw.TableRow(
                    decoration: pw.BoxDecoration(
                      color: i.isEven ? PdfColors.grey100 : PdfColors.white,
                    ),
                    children: [
                      _cell('${i + 1}', font),
                      _cell(_raportItems[i].mapelNama, font),
                      _cell(_raportItems[i].nilaiAkhir.toStringAsFixed(1), font, center: true),
                      _cell(_raportItems[i].predikat, font, center: true),
                    ],
                  ),
              ],
            ),
            pw.SizedBox(height: 14),

            // ===== NARASI =====
            pw.Text('B. NARASI CAPAIAN PEMBELAJARAN',
              style: pw.TextStyle(font: fontBold, fontSize: 11)),
            pw.SizedBox(height: 6),
            for (int i = 0; i < _raportItems.length; i++) ...[
              pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                pw.SizedBox(width: 20,
                  child: pw.Text('${i + 1}.', style: pw.TextStyle(font: fontBold, fontSize: 9))),
                pw.Expanded(child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(_raportItems[i].mapelNama,
                      style: pw.TextStyle(font: fontBold, fontSize: 9)),
                    pw.Text(_raportItems[i].narasi,
                      style: pw.TextStyle(font: font, fontSize: 9)),
                  ],
                )),
              ]),
              pw.SizedBox(height: 4),
            ],
            pw.SizedBox(height: 20),

            // ===== TANDA TANGAN =====
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    pw.Text('Orang Tua / Wali', style: pw.TextStyle(font: font, fontSize: 10)),
                    pw.SizedBox(height: 50),
                    pw.Text('(____________________)', style: pw.TextStyle(font: font, fontSize: 10)),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    pw.Text('Binjai, ${_dateNow()}', style: pw.TextStyle(font: font, fontSize: 10)),
                    pw.Text('Kepala Sekolah,', style: pw.TextStyle(font: font, fontSize: 10)),
                    pw.SizedBox(height: 40),
                    pw.Text(_kepalaSekolah,
                      style: pw.TextStyle(font: fontBold, fontSize: 10)),
                    pw.Text('NIP. $_nipKepsek',
                      style: pw.TextStyle(font: font, fontSize: 10)),
                  ],
                ),
              ],
            ),
          ],
        ),
      );

      await Printing.layoutPdf(
        onLayout: (PdfPageFormat format) async => pdf.save(),
        name: 'Raport_${widget.siswa.nama}_${widget.tahunAjaran}_${widget.semester}',
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal generate PDF: $e'), backgroundColor: Colors.red),
      );
    } finally {
      setState(() { _generating = false; });
    }
  }

  pw.TableRow _infoRow(String label, String value, pw.Font font, pw.Font bold) {
    return pw.TableRow(children: [
      pw.Padding(padding: const pw.EdgeInsets.symmetric(vertical: 2),
        child: pw.Text(label, style: pw.TextStyle(font: bold, fontSize: 10))),
      pw.Padding(padding: const pw.EdgeInsets.symmetric(vertical: 2),
        child: pw.Text(':', style: pw.TextStyle(font: font, fontSize: 10))),
      pw.Padding(padding: const pw.EdgeInsets.symmetric(vertical: 2),
        child: pw.Text(value, style: pw.TextStyle(font: font, fontSize: 10))),
    ]);
  }

  pw.Widget _cell(String text, pw.Font font, {bool isHeader = false, bool center = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          font: font,
          fontSize: 9,
          color: isHeader ? PdfColors.white : PdfColors.black,
        ),
        textAlign: (isHeader || center) ? pw.TextAlign.center : pw.TextAlign.left,
      ),
    );
  }

  String _dateNow() {
    final now = DateTime.now();
    const months = ['Januari','Februari','Maret','April','Mei','Juni',
      'Juli','Agustus','September','Oktober','November','Desember'];
    return '${now.day} ${months[now.month - 1]} ${now.year}';
  }

  Color _predikatColor(String p) {
    switch (p) {
      case 'A': return Colors.green.shade700;
      case 'B': return Colors.blue.shade700;
      case 'C': return Colors.orange.shade700;
      default:  return Colors.red.shade700;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Raport ${widget.siswa.nama}'),
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
        actions: [
          if (!_loading && _error == null)
            TextButton.icon(
              onPressed: _generating ? null : _cetakRaport,
              icon: _generating
                  ? const SizedBox(width: 18, height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.print, color: Colors.white),
              label: Text(_generating ? 'Generating...' : 'Cetak PDF',
                style: const TextStyle(color: Colors.white)),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.error_outline, color: Colors.red, size: 48),
                      const SizedBox(height: 8),
                      Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.red)),
                      const SizedBox(height: 12),
                      ElevatedButton(onPressed: _loadData, child: const Text('Coba Lagi')),
                    ],
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ===== Info Siswa Card =====
                      Card(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(children: [
                                const Icon(Icons.person, color: Color(0xFF1565C0)),
                                const SizedBox(width: 8),
                                const Text('Data Siswa',
                                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                              ]),
                              const Divider(),
                              _infoTile('Nama', widget.siswa.nama),
                              _infoTile('NIS', widget.siswa.nis),
                              _infoTile('NISN', widget.siswa.nisn ?? '-'),
                              _infoTile('Kelas', widget.siswa.kelas ?? '-'),
                              _infoTile('Orang Tua', widget.siswa.namaOrtu ?? '-'),
                              _infoTile('Tahun Ajaran', widget.tahunAjaran),
                              _infoTile('Semester', widget.semester),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // ===== Tabel Nilai =====
                      const Text('Nilai Akademik',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF1565C0))),
                      const SizedBox(height: 8),
                      Card(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Table(
                            border: TableBorder.all(color: Colors.grey.shade200, width: 0.5),
                            columnWidths: const {
                              0: FixedColumnWidth(32),
                              1: FlexColumnWidth(3),
                              2: FixedColumnWidth(72),
                              3: FixedColumnWidth(60),
                            },
                            children: [
                              TableRow(
                                decoration: const BoxDecoration(color: Color(0xFF1565C0)),
                                children: [
                                  _tableHeader('No'),
                                  _tableHeader('Mata Pelajaran'),
                                  _tableHeader('Nilai'),
                                  _tableHeader('Predikat'),
                                ],
                              ),
                              for (int i = 0; i < _raportItems.length; i++)
                                TableRow(
                                  decoration: BoxDecoration(
                                    color: i.isEven ? Colors.grey.shade50 : Colors.white,
                                  ),
                                  children: [
                                    _tableCell('${i + 1}', center: true),
                                    _tableCell(_raportItems[i].mapelNama),
                                    _tableCell(_raportItems[i].nilaiAkhir.toStringAsFixed(1), center: true),
                                    _tableCellPredikat(_raportItems[i].predikat),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // ===== Narasi =====
                      const Text('Narasi Capaian Pembelajaran',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF1565C0))),
                      const SizedBox(height: 8),
                      for (final item in _raportItems)
                        Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(children: [
                                  Container(
                                    width: 32, height: 32,
                                    decoration: BoxDecoration(
                                      color: _predikatColor(item.predikat).withOpacity(0.15),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Center(
                                      child: Text(item.predikat,
                                        style: TextStyle(
                                          color: _predikatColor(item.predikat),
                                          fontWeight: FontWeight.bold,
                                        )),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(item.mapelNama,
                                      style: const TextStyle(fontWeight: FontWeight.bold)),
                                  ),
                                  Text(item.nilaiAkhir.toStringAsFixed(1),
                                    style: TextStyle(
                                      color: _predikatColor(item.predikat),
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                    )),
                                ]),
                                const SizedBox(height: 8),
                                Text(item.narasi,
                                  style: const TextStyle(fontSize: 13, height: 1.5)),
                              ],
                            ),
                          ),
                        ),

                      const SizedBox(height: 20),
                      // Cetak button at bottom
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _generating ? null : _cetakRaport,
                          icon: _generating
                              ? const SizedBox(width: 20, height: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : const Icon(Icons.print),
                          label: Text(_generating ? 'Membuat PDF...' : 'Cetak PDF Raport'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF1565C0),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
    );
  }

  Widget _infoTile(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 100, child: Text(label, style: const TextStyle(color: Colors.grey))),
          const Text(': '),
          Expanded(child: Text(value, style: const TextStyle(fontWeight: FontWeight.w500))),
        ],
      ),
    );
  }

  Widget _tableHeader(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      child: Text(text,
        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
        textAlign: TextAlign.center),
    );
  }

  Widget _tableCell(String text, {bool center = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      child: Text(text,
        style: const TextStyle(fontSize: 13),
        textAlign: center ? TextAlign.center : TextAlign.left),
    );
  }

  Widget _tableCellPredikat(String predikat) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: _predikatColor(predikat).withOpacity(0.15),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(predikat,
            style: TextStyle(
              color: _predikatColor(predikat),
              fontWeight: FontWeight.bold,
              fontSize: 13,
            )),
        ),
      ),
    );
  }
}
