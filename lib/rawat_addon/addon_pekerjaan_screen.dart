import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'addon_absensi_screen.dart';
import 'addon_export_report.dart';
import 'addon_models.dart';
import 'addon_storage.dart';

class AddonPekerjaanScreen extends StatefulWidget {
  const AddonPekerjaanScreen({super.key});

  @override
  State<AddonPekerjaanScreen> createState() => _AddonPekerjaanScreenState();
}

class _AddonPekerjaanScreenState extends State<AddonPekerjaanScreen> {
  final _tglCtrl = TextEditingController(text: DateFormat('yyyy-MM-dd').format(DateTime.now()));
  final _kopCtrl = TextEditingController(text: 'PT Kencana Agri - Afdeling Plasma BSP');
  final _blokCtrl = TextEditingController(text: 'BLOK A01');
  final _realHiCtrl = TextEditingController(text: '2.0');

  // Pupuk
  final _jenisPupukCtrl = TextEditingController(text: 'NPK 13.6.27');
  final _sphCtrl = TextEditingController(text: '136');
  final _luasCtrl = TextEditingController(text: '25.0');
  final _pokokCtrl = TextEditingController(text: '3400');
  final _rekPupukCtrl = TextEditingController(text: '1700');
  final _realPupukHaCtrl = TextEditingController(text: '2.0');
  final _realPupukPkkCtrl = TextEditingController(text: '272');
  final _realPupukKgCtrl = TextEditingController(text: '136');

  // Crash Program HI
  final _tebasHiCtrl = TextEditingController(text: '1.5');
  final _pruningHiCtrl = TextEditingController(text: '200');

  String _jenisPekerjaan = 'Chemis Gawangan';
  final _jenisList = ['Chemis Gawangan', 'CPT', 'Oles Anak Kayu', 'Pemupukan'];

  List<AddonPekerjaanLog> _logs = [];
  List<AddonKemandoran> _kemList = [];
  List<AddonTargetBlok> _targets = [];

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    final logs = await AddonStorage.loadLogs();
    final kem = await AddonStorage.loadKemandoran();
    final targets = await AddonStorage.loadTargets();
    if (!mounted) return;
    setState(() {
      _logs = logs;
      _kemList = kem;
      _targets = targets;
    });
  }

  void _editTargetBlok(AddonTargetBlok t, int idx) {
    final tTebasCtrl = TextEditingController(text: t.targetTebasBulanHa.toString());
    final tPrunCtrl = TextEditingController(text: t.targetPruningBulanPokok.toString());
    final rTebasCtrl = TextEditingController(text: t.realAwalTebasHa.toString());
    final rPrunCtrl = TextEditingController(text: t.realAwalPruningPokok.toString());
    final rekPupukCtrl = TextEditingController(text: t.rekomendasiPupukKg.toString());

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Target Blok ${t.blok}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: tTebasCtrl, decoration: const InputDecoration(labelText: 'Target Tebas/Bln (Ha)')),
              TextField(controller: rTebasCtrl, decoration: const InputDecoration(labelText: 'Real Awal Tebas (Ha)')),
              TextField(controller: tPrunCtrl, decoration: const InputDecoration(labelText: 'Target Pruning/Bln (Pokok)')),
              TextField(controller: rPrunCtrl, decoration: const InputDecoration(labelText: 'Real Awal Pruning (Pokok)')),
              TextField(controller: rekPupukCtrl, decoration: const InputDecoration(labelText: 'Rekomendasi Pupuk (Kg)')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () async {
              setState(() {
                _targets[idx] = AddonTargetBlok(
                  blok: t.blok,
                  sph: t.sph,
                  luasHa: t.luasHa,
                  jumlahPokok: t.jumlahPokok,
                  rekomendasiPupukKg: double.tryParse(rekPupukCtrl.text) ?? t.rekomendasiPupukKg,
                  targetTebasBulanHa: double.tryParse(tTebasCtrl.text) ?? t.targetTebasBulanHa,
                  targetPruningBulanPokok: int.tryParse(tPrunCtrl.text) ?? t.targetPruningBulanPokok,
                  realAwalTebasHa: double.tryParse(rTebasCtrl.text) ?? t.realAwalTebasHa,
                  realAwalPruningPokok: int.tryParse(rPrunCtrl.text) ?? t.realAwalPruningPokok,
                );
              });
              await AddonStorage.saveTargets(_targets);
              if (mounted) Navigator.pop(context);
            },
            child: const Text('Simpan Target'),
          ),
        ],
      ),
    );
  }

  Future<void> _simpanLog() async {
    final item = AddonPekerjaanLog(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      tanggal: _tglCtrl.text.trim(),
      kopAfdeling: _kopCtrl.text.trim(),
      jenisPekerjaan: _jenisPekerjaan,
      blok: _blokCtrl.text.trim().toUpperCase(),
      realHiHa: double.tryParse(_realHiCtrl.text) ?? 0,
      jenisPupuk: _jenisPupukCtrl.text.trim(),
      sph: int.tryParse(_sphCtrl.text) ?? 136,
      luasHa: double.tryParse(_luasCtrl.text) ?? 0,
      pokok: int.tryParse(_pokokCtrl.text) ?? 0,
      rekomendasiPupukKg: double.tryParse(_rekPupukCtrl.text) ?? 0,
      realPupukHa: double.tryParse(_realPupukHaCtrl.text) ?? 0,
      realPupukPokok: int.tryParse(_realPupukPkkCtrl.text) ?? 0,
      realPupukKg: double.tryParse(_realPupukKgCtrl.text) ?? 0,
      tebasHiHa: double.tryParse(_tebasHiCtrl.text) ?? 0,
      pruningHiPokok: int.tryParse(_pruningHiCtrl.text) ?? 0,
    );

    setState(() => _logs.insert(0, item));
    await AddonStorage.saveLogs(_logs);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Data pekerjaan, material, pupuk & crash program tersimpan.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final hiHa = double.tryParse(_realHiCtrl.text) ?? 0;
    final shiHa = AddonExportReport.hitungShiHa(
      allLogs: _logs,
      blok: _blokCtrl.text,
      tanggal: _tglCtrl.text,
      currentHi: hiHa,
    );

    final previewLog = AddonPekerjaanLog(
      id: 'tmp',
      tanggal: _tglCtrl.text,
      kopAfdeling: _kopCtrl.text,
      jenisPekerjaan: _jenisPekerjaan,
      blok: _blokCtrl.text,
      realHiHa: hiHa,
    );
    final matHi = previewLog.hitungMaterialDariHa(hiHa);
    final matShi = previewLog.hitungMaterialDariHa(shiHa);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pekerjaan, Material & Crash Program'),
        actions: [
          IconButton(
            tooltip: 'Master Absensi Kemandoran',
            icon: const Icon(Icons.fact_check),
            onPressed: () async {
              await Navigator.push(context, MaterialPageRoute(builder: (_) => const AddonAbsensiScreen()));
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
                  const Text('Data Utama & Realisasi HI / SHI', style: TextStyle(fontWeight: FontWeight.bold)),
                  TextField(
                    controller: _tglCtrl,
                    decoration: const InputDecoration(labelText: 'Tanggal (YYYY-MM-DD)'),
                    onChanged: (_) => setState(() {}),
                  ),
                  TextField(controller: _kopCtrl, decoration: const InputDecoration(labelText: 'Kop / Afdeling')),
                  DropdownButtonFormField<String>(
                    value: _jenisPekerjaan,
                    decoration: const InputDecoration(labelText: 'Jenis Pekerjaan Material'),
                    items: _jenisList.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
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
                    controller: _realHiCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Real HI (Ha)'),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 6),
                  Text('Real SHI (Otomatis): ${shiHa.toStringAsFixed(2)} Ha',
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
                  const SizedBox(height: 4),
                  ...matHi.keys.map((k) {
                    final vHi = matHi[k] ?? 0;
                    final vShi = matShi[k] ?? 0;
                    return Text('• $k -> HI: ${vHi.toStringAsFixed(3)} | SHI: ${vShi.toStringAsFixed(3)}');
                  }),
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
                  const Text('Pupuk (Jenis, Blok, SPH, Luas, Pokok, Rekomendasi & Realisasi)',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  TextField(controller: _jenisPupukCtrl, decoration: const InputDecoration(labelText: 'Jenis Pupuk')),
                  Row(
                    children: [
                      Expanded(child: TextField(controller: _sphCtrl, decoration: const InputDecoration(labelText: 'SPH'))),
                      const SizedBox(width: 8),
                      Expanded(child: TextField(controller: _luasCtrl, decoration: const InputDecoration(labelText: 'Luas (Ha)'))),
                      const SizedBox(width: 8),
                      Expanded(child: TextField(controller: _pokokCtrl, decoration: const InputDecoration(labelText: 'Pokok'))),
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
                    decoration: const InputDecoration(labelText: 'Tebas Gawangan - Realisasi HI (Ha)'),
                  ),
                  TextField(
                    controller: _pruningHiCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Pruning - Realisasi HI (Pokok)'),
                  ),
                  const SizedBox(height: 8),
                  const Text('Master Data Target Rincian per Blok (Ketuk untuk edit target):',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  ..._targets.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final t = entry.value;
                    final shiTebas = t.realAwalTebasHa +
                        _logs
                            .where((x) =>
                                x.blok.toUpperCase() == t.blok.toUpperCase() &&
                                x.tanggal.compareTo(_tglCtrl.text) <= 0)
                            .fold<double>(0.0, (s, x) => s + x.tebasHiHa);
                    final sisaTebas = (t.targetTebasBulanHa - shiTebas).clamp(0.0, 9999999.0);

                    final shiPrun = t.realAwalPruningPokok +
                        _logs
                            .where((x) =>
                                x.blok.toUpperCase() == t.blok.toUpperCase() &&
                                x.tanggal.compareTo(_tglCtrl.text) <= 0)
                            .fold<int>(0, (s, x) => s + x.pruningHiPokok);
                    final sisaPrun = (t.targetPruningBulanPokok - shiPrun).clamp(0, 999999999);

                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text('${t.blok} • SPH ${t.sph} • Luas ${t.luasHa} Ha • Pkk ${t.jumlahPokok}'),
                      subtitle: Text(
                          'Tebas: Target ${t.targetTebasBulanHa} Ha, SHI ${shiTebas.toStringAsFixed(2)} Ha, Sisa ${sisaTebas.toStringAsFixed(2)} Ha\n'
                          'Pruning: Target ${t.targetPruningBulanPokok} Pkk, SHI $shiPrun Pkk, Sisa $sisaPrun Pkk | Rek Pupuk ${t.rekomendasiPupukKg} kg'),
                      trailing: const Icon(Icons.edit, size: 18),
                      onTap: () => _editTargetBlok(t, idx),
                    );
                  }),
                ],
              ),
            ),
          ),
          ElevatedButton.icon(
            onPressed: _simpanLog,
            icon: const Icon(Icons.save),
            label: const Text('SIMPAN DATA HARIAN'),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final f = await AddonExportReport.saveExcelRekap(
                      kopAfdeling: _kopCtrl.text,
                      tanggalAcuan: _tglCtrl.text,
                      logs: _logs,
                      targets: _targets,
                    );
                    await AddonExportReport.bagikanFile(
                      f,
                      'Rekap Rawat (Per Blok, Mingguan, Bulanan)',
                    );
                  },
                  icon: const Icon(Icons.table_chart, size: 18),
                  label: const Text('Save Excel', style: TextStyle(fontSize: 12)),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => AddonExportReport.bagikanTeks(
                    AddonExportReport.buatLaporanWaHarian(
                      tanggal: _tglCtrl.text,
                      kopAfdeling: _kopCtrl.text,
                      allLogs: _logs,
                      kemandoranList: _kemList,
                      targets: _targets,
                    ),
                    'Laporan WA Harian',
                  ),
                  icon: const Icon(Icons.chat, size: 18),
                  label: const Text('WA Harian', style: TextStyle(fontSize: 12)),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => AddonExportReport.bagikanTeks(
                    AddonExportReport.buatPosterHarianHiShi(
                      tanggal: _tglCtrl.text,
                      kopAfdeling: _kopCtrl.text,
                      allLogs: _logs,
                      kemandoranList: _kemList,
                    ),
                    'Poster Harian HI/SHI',
                  ),
                  icon: const Icon(Icons.campaign, size: 18),
                  label: const Text('Poster HI/SHI', style: TextStyle(fontSize: 12)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
