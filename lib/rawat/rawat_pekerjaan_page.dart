import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'rawat_absensi_page.dart';
import 'rawat_excel.dart';
import 'rawat_models.dart';
import 'rawat_report.dart';
import 'rawat_storage.dart';

class RawatPekerjaanPage extends StatefulWidget {
  const RawatPekerjaanPage({super.key});

  @override
  State<RawatPekerjaanPage> createState() => _RawatPekerjaanPageState();
}

class _RawatPekerjaanPageState extends State<RawatPekerjaanPage> {
  final _tglCtrl = TextEditingController(text: DateFormat('yyyy-MM-dd').format(DateTime.now()));
  final _kopCtrl = TextEditingController(text: 'PT Kencana Agri - Afdeling Plasma BSP');
  final _blokCtrl = TextEditingController(text: 'BLOK A01');
  final _realHiHaCtrl = TextEditingController(text: '2.5');
  final _jenisPupukCtrl = TextEditingController(text: 'NPK 13.6.27');
  final _sphCtrl = TextEditingController(text: '136');
  final _luasBlokCtrl = TextEditingController(text: '25.0');
  final _pokokBlokCtrl = TextEditingController(text: '3400');
  final _rekPupukCtrl = TextEditingController(text: '1700');
  final _realPupukHaCtrl = TextEditingController(text: '2.5');
  final _realPupukPkkCtrl = TextEditingController(text: '340');
  final _realPupukKgCtrl = TextEditingController(text: '170');
  final _tebasHiCtrl = TextEditingController(text: '2.0');
  final _pruningHiCtrl = TextEditingController(text: '250');

  String _jenisPekerjaan = 'Chemis Gawangan';
  final _daftarPekerjaan = ['Chemis Gawangan', 'CPT', 'Oles Anak Kayu', 'Pemupukan'];

  List<LogPekerjaanRawat> _logs = [];
  List<KemandoranAbsensi> _kemandoran = [];
  List<BlokTargetRawat> _blokTargets = [];

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    final logs = await RawatStorage.loadLogs();
    final kem = await RawatStorage.loadKemandoran();
    final bt = await RawatStorage.loadBlokTargets();
    setState(() {
      _logs = logs;
      _kemandoran = kem;
      _blokTargets = bt;
    });
  }

  double _akumulasiBlokHa(String blok) =>
      _logs.where((x) => x.blok.toUpperCase() == blok.toUpperCase()).fold(0.0, (s, x) => s + x.realHiHa);

  Future<void> _simpanLog() async {
    final log = LogPekerjaanRawat(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      tanggal: _tglCtrl.text.trim(),
      kopAfdeling: _kopCtrl.text.trim(),
      jenisPekerjaan: _jenisPekerjaan,
      blok: _blokCtrl.text.trim().toUpperCase(),
      realHiHa: double.tryParse(_realHiHaCtrl.text) ?? 0,
      jenisPupuk: _jenisPupukCtrl.text.trim(),
      sph: int.tryParse(_sphCtrl.text) ?? 136,
      luasBlokHa: double.tryParse(_luasBlokCtrl.text) ?? 0,
      pokokBlok: int.tryParse(_pokokBlokCtrl.text) ?? 0,
      rekomendasiKg: double.tryParse(_rekPupukCtrl.text) ?? 0,
      realisasiPupukHa: double.tryParse(_realPupukHaCtrl.text) ?? 0,
      realisasiPupukPokok: int.tryParse(_realPupukPkkCtrl.text) ?? 0,
      realisasiPupukKg: double.tryParse(_realPupukKgCtrl.text) ?? 0,
      tebasHariIniHa: double.tryParse(_tebasHiCtrl.text) ?? 0,
      pruningHariIniPokok: int.tryParse(_pruningHiCtrl.text) ?? 0,
    );

    setState(() => _logs.insert(0, log));
    await RawatStorage.saveLogs(_logs);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Realisasi HI/SHI, Material & Crash Program tersimpan offline.')),
      );
    }
  }

  Future<void> _saveExcel() async {
    final file = await RawatExcel.generateExcel(
      kopAfdeling: _kopCtrl.text.trim(),
      logs: _logs,
      blokTargets: _blokTargets,
    );
    await Share.shareXFiles([XFile(file.path)], text: 'Rekap Rawat (Per Blok, Mingguan, Bulanan)');
  }

  @override
  Widget build(BuildContext context) {
    final haHi = double.tryParse(_realHiHaCtrl.text) ?? 0;
    final shiOtomatis = _akumulasiBlokHa(_blokCtrl.text) + haHi;
    final matPreview = LogPekerjaanRawat(
      id: 'preview',
      tanggal: _tglCtrl.text,
      kopAfdeling: _kopCtrl.text,
      jenisPekerjaan: _jenisPekerjaan,
      blok: _blokCtrl.text,
      realHiHa: haHi,
    ).hitungMaterial(haHi);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pekerjaan, Material & Crash Program'),
        actions: [
          IconButton(
            tooltip: 'Master Absensi Kemandoran',
            icon: const Icon(Icons.fact_check),
            onPressed: () async {
              await Navigator.push(context, MaterialPageRoute(builder: (_) => const RawatAbsensiPage()));
              _loadAll();
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Header & Realisasi HI / SHI', style: TextStyle(fontWeight: FontWeight.bold)),
                  TextField(controller: _tglCtrl, decoration: const InputDecoration(labelText: 'Tanggal (YYYY-MM-DD)')),
                  TextField(controller: _kopCtrl, decoration: const InputDecoration(labelText: 'Kop / Afdeling')),
                  DropdownButtonFormField<String>(
                    value: _jenisPekerjaan,
                    decoration: const InputDecoration(labelText: 'Jenis Pekerjaan Material'),
                    items: _daftarPekerjaan.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _jenisPekerjaan = v);
                    },
                  ),
                  TextField(
                    controller: _blokCtrl,
                    decoration: const InputDecoration(labelText: 'Blok'),
                    onChanged: (_) => setState(() {}),
                  ),
                  TextField(
                    controller: _realHiHaCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Real HI (Ha)'),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 6),
                  Text('Real SHI (Otomatis): ${shiOtomatis.toStringAsFixed(2)} Ha',
                      style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1B5E20))),
                ],
              ),
            ),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Penggunaan Material HI & SHI (Otomatis)', style: TextStyle(fontWeight: FontWeight.bold)),
                  ...matPreview.entries.map((e) => Text('• ${e.key}: ${e.value.toStringAsFixed(3)}')),
                ],
              ),
            ),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Pupuk (SPH, Luas, Pokok, Rekomendasi & Realisasi)', style: TextStyle(fontWeight: FontWeight.bold)),
                  TextField(controller: _jenisPupukCtrl, decoration: const InputDecoration(labelText: 'Jenis Pupuk')),
                  Row(
                    children: [
                      Expanded(child: TextField(controller: _sphCtrl, decoration: const InputDecoration(labelText: 'SPH'))),
                      const SizedBox(width: 8),
                      Expanded(child: TextField(controller: _luasBlokCtrl, decoration: const InputDecoration(labelText: 'Luas (Ha)'))),
                      const SizedBox(width: 8),
                      Expanded(child: TextField(controller: _pokokBlokCtrl, decoration: const InputDecoration(labelText: 'Pokok'))),
                    ],
                  ),
                  TextField(controller: _rekPupukCtrl, decoration: const InputDecoration(labelText: 'Rekomendasi per Blok (Kg)')),
                  Row(
                    children: [
                      Expanded(child: TextField(controller: _realPupukHaCtrl, decoration: const InputDecoration(labelText: 'Real (Ha)'))),
                      const SizedBox(width: 8),
                      Expanded(child: TextField(controller: _realPupukPkkCtrl, decoration: const InputDecoration(labelText: 'Real (Pkk)'))),
                      const SizedBox(width: 8),
                      Expanded(child: TextField(controller: _realPupukKgCtrl, decoration: const InputDecoration(labelText: 'Real (Kg)'))),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Pekerjaan Crash Program (Tebas Gawangan & Pruning)',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  TextField(
                    controller: _tebasHiCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Tebas Gawangan - Realisasi HI/SHI (Ha)'),
                  ),
                  TextField(
                    controller: _pruningHiCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Pruning - Realisasi HI/SHI (Pokok)'),
                  ),
                  const SizedBox(height: 8),
                  const Text('Master Data Target Rincian per Blok:', style: TextStyle(fontWeight: FontWeight.w600)),
                  ..._blokTargets.map((b) {
                    final sisaHa = (b.targetTebasHa - b.realHiTebasHa).clamp(0.0, 999999.0);
                    final sisaPkk = (b.targetPruningPokok - b.realHiPruningPokok).clamp(0, 99999999);
                    return Text(
                        '• ${b.blok}: Tebas Target ${b.targetTebasHa} Ha (Sisa ${sisaHa.toStringAsFixed(2)} Ha) | '
                        'Pruning Target ${b.targetPruningPokok} Pkk (Sisa $sisaPkk Pkk)');
                  }),
                ],
              ),
            ),
          ),
          ElevatedButton.icon(
            onPressed: _simpanLog,
            icon: const Icon(Icons.save),
            label: const Text('SIMPAN REALISASI HARIAN'),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _saveExcel,
                  icon: const Icon(Icons.table_chart),
                  label: const Text('Save Excel'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => RawatReport.shareTeks(
                    RawatReport.buatLaporanWaHarian(
                      tanggal: _tglCtrl.text,
                      kopAfdeling: _kopCtrl.text,
                      logsHariIni: _logs.where((x) => x.tanggal == _tglCtrl.text).toList(),
                      kemandoranList: _kemandoran,
                      blokTargets: _blokTargets,
                    ),
                    'Laporan WA Harian',
                  ),
                  icon: const Icon(Icons.chat),
                  label: const Text('Laporan WA'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => RawatReport.shareTeks(
                    RawatReport.buatPosterHarian(
                      tanggal: _tglCtrl.text,
                      kopAfdeling: _kopCtrl.text,
                      logsHariIni: _logs.where((x) => x.tanggal == _tglCtrl.text).toList(),
                      kemandoranList: _kemandoran,
                    ),
                    'Poster Harian HI/SHI',
                  ),
                  icon: const Icon(Icons.campaign),
                  label: const Text('Poster HI/SHI'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
