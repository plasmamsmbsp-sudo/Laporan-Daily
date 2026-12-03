import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/ops_models.dart';
import '../services/storage_service.dart';
import '../services/wa_formatter_service.dart';

class InputRealisasiScreen extends StatefulWidget {
  final RealisasiLaporan? existing;     // Mode Edit laporan lama
  final RealisasiLaporan? continueFrom; // Mode Lanjutkan hari berikutnya
  const InputRealisasiScreen({super.key, this.existing, this.continueFrom});

  @override
  State<InputRealisasiScreen> createState() => _InputRealisasiScreenState();
}

class _InputRealisasiScreenState extends State<InputRealisasiScreen> {
  DateTime _tanggal = DateTime.now();
  String _selectedKoperasi = 'KOP. BSP';
  String _selectedMandor = '';
  KategoriPekerjaanConfig? _selectedKategori;
  final TextEditingController _namaAktivitasCtrl = TextEditingController();
  final TextEditingController _catatanCtrl = TextEditingController();

  List<String> _koperasiList = [];
  List<String> _mandorList = [];
  List<KategoriPekerjaanConfig> _kategoriList = [];

  final List<_SubFormController> _subControllers = [];
  bool _isContinuedMode = false;

  @override
  void initState() {
    super.initState();
    _initMaster();
  }

  Future<void> _initMaster() async {
    final kops = await StorageService.getKoperasiList();
    final mands = await StorageService.getMandorList();
    final kats = await StorageService.getKategoriList();

    setState(() {
      _koperasiList = kops;
      _mandorList = mands;
      _kategoriList = kats;
    });

    if (widget.existing != null) {
      final ex = widget.existing!;
      setState(() {
        _tanggal = ex.tanggal;
        _selectedKoperasi = ex.koperasi;
        _selectedMandor = ex.mandor;
        _namaAktivitasCtrl.text = ex.namaAktivitas;
        _catatanCtrl.text = ex.catatan;
        _selectedKategori = kats.firstWhere(
          (k) => k.id == ex.kategoriId,
          orElse: () => kats.first,
        );
        _subControllers.clear();
        for (final item in ex.items) {
          _subControllers.add(_SubFormController.fromExisting(item));
        }
      });
    } else if (widget.continueFrom != null) {
      final prev = widget.continueFrom!;
      setState(() {
        _tanggal = DateTime.now();
        _selectedKoperasi = prev.koperasi;
        _selectedMandor = prev.mandor;
        _namaAktivitasCtrl.text = prev.namaAktivitas;
        _selectedKategori = kats.firstWhere(
          (k) => k.id == prev.kategoriId,
          orElse: () => kats.first,
        );
      });
      _applyContinuedFrom(prev);
    } else {
      _selectedKoperasi = kops.first;
      _selectedMandor = mands.first;
      await _loadDefaultOrPrevious(kats.first);
    }
  }

  Future<void> _loadDefaultOrPrevious(KategoriPekerjaanConfig kat) async {
    final latest = await StorageService.getLatestLaporan(
      kategoriId: kat.id,
      koperasi: _selectedKoperasi,
      mandor: _selectedMandor,
    );

    if (latest != null && widget.existing == null) {
      setState(() {
        _selectedKategori = kat;
        _namaAktivitasCtrl.text = latest.namaAktivitas;
      });
      _applyContinuedFrom(latest);
      return;
    }

    setState(() {
      _isContinuedMode = false;
      _selectedKategori = kat;
      _namaAktivitasCtrl.text = kat.nama;
      _subControllers.clear();

      if (kat.template == JenisTemplate.panenDual) {
        _subControllers.add(_SubFormController(
          subJudul: 'HA PANEN',
          satuan: 'Ha',
          targetBulan: '316',
          hkEfektif: '24',
          targetShi: '13',
          prevActualShi: 0,
          actualHi: '0',
          sisaHari: '23',
        ));
        _subControllers.add(_SubFormController(
          subJudul: 'TONASE PANEN',
          satuan: 'ton',
          targetBulan: '60',
          hkEfektif: '24',
          targetShi: '2.5',
          prevActualShi: 0,
          actualHi: '0',
          sisaHari: '23',
          bjr: '9',
        ));
      } else if (kat.defaultSubItems.isNotEmpty) {
        for (final sub in kat.defaultSubItems) {
          _subControllers.add(_SubFormController(
            subJudul: sub,
            satuan: kat.defaultSatuan,
          ));
        }
      } else {
        _subControllers.add(_SubFormController(
          subJudul: kat.nama,
          satuan: kat.defaultSatuan,
        ));
      }
    });
  }

  void _applyContinuedFrom(RealisasiLaporan prev) {
    setState(() {
      _isContinuedMode = true;
      _subControllers.clear();
      for (final item in prev.items) {
        final nextTargetShi = item.targetShi + item.targetPerHari;
        final nextSisaHari = (item.sisaHari - 1) < 0 ? 0 : (item.sisaHari - 1);
        _subControllers.add(_SubFormController(
          subJudul: item.subJudul,
          periode: item.periodeLabel,
          ketHari: item.ketHari,
          satuan: item.satuan,
          targetBulan: _cleanNum(item.targetBulan),
          hkEfektif: _cleanNum(item.hariKerjaEfektif),
          targetShi: _cleanNum(nextTargetShi),
          prevActualShi: item.actualShi,
          actualHi: '0',
          sisaHari: _cleanNum(nextSisaHari),
          bjr: _cleanNum(item.bjr ?? 0),
          prevJjgShi: item.jjgShi ?? 0,
          jjgHi: '0',
        ));
      }
    });
  }

  String _cleanNum(double v) {
    if (v == v.roundToDouble()) return v.toInt().toString();
    return v.toStringAsFixed(2);
  }

  Future<void> _simpan() async {
    if (_selectedKategori == null) return;
    final items = _subControllers.map((c) => c.toItem()).toList();
    final laporan = RealisasiLaporan(
      id: widget.existing?.id ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      tanggal: _tanggal,
      koperasi: _selectedKoperasi,
      mandor: _selectedMandor,
      kategoriId: _selectedKategori!.id,
      namaAktivitas: _namaAktivitasCtrl.text.trim(),
      jenisTemplate: _selectedKategori!.template,
      items: items,
      catatan: _catatanCtrl.text.trim(),
    );
    await StorageService.saveLaporan(laporan);
    if (mounted) Navigator.pop(context);
  }
   @override
  Widget build(BuildContext context) {
    if (_kategoriList.isEmpty) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existing != null
            ? 'Edit Realisasi'
            : (_isContinuedMode
                ? 'Lanjutkan Realisasi'
                : 'Input Realisasi Baru')),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_isContinuedMode && widget.existing == null)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFDCFCE7),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFF16A34A)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.auto_mode, color: Color(0xFF15803D)),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Mode Lanjutan Aktif: Target & SHI sebelumnya dimuat otomatis. Cukup isi Actual HI hari ini!',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF14532D)),
                    ),
                  ),
                ],
              ),
            ),

          DropdownButtonFormField<KategoriPekerjaanConfig>(
            value: _selectedKategori,
            decoration: const InputDecoration(
              labelText: 'Jenis Pekerjaan / Template WA',
              border: OutlineInputBorder(),
            ),
            items: _kategoriList
                .map((k) => DropdownMenuItem(value: k, child: Text(k.nama)))
                .toList(),
            onChanged: (val) {
              if (val != null) _loadDefaultOrPrevious(val);
            },
          ),
          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _tanggal,
                      firstDate: DateTime(2024),
                      lastDate: DateTime(2030),
                    );
                    if (picked != null) setState(() => _tanggal = picked);
                  },
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Tanggal',
                      border: OutlineInputBorder(),
                    ),
                    child: Text(DateFormat('dd/MM/yyyy').format(_tanggal)),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _koperasiList.contains(_selectedKoperasi)
                      ? _selectedKoperasi
                      : null,
                  decoration: const InputDecoration(
                    labelText: 'Unit / Koperasi',
                    border: OutlineInputBorder(),
                  ),
                  items: _koperasiList
                      .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                      .toList(),
                  onChanged: (v) {
                    setState(() => _selectedKoperasi = v!);
                    if (_selectedKategori != null && widget.existing == null) {
                      _loadDefaultOrPrevious(_selectedKategori!);
                    }
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          DropdownButtonFormField<String>(
            value: _mandorList.contains(_selectedMandor) ? _selectedMandor : null,
            decoration: const InputDecoration(
              labelText: 'Nama Mandor',
              border: OutlineInputBorder(),
            ),
            items: _mandorList
                .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                .toList(),
            onChanged: (v) {
              setState(() => _selectedMandor = v!);
              if (_selectedKategori != null && widget.existing == null) {
                _loadDefaultOrPrevious(_selectedKategori!);
              }
            },
          ),
          const SizedBox(height: 12),

          TextFormField(
            controller: _namaAktivitasCtrl,
            decoration: const InputDecoration(
              labelText: 'Judul Aktivitas di Laporan WA',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),

          ...List.generate(_subControllers.length, (idx) {
            final sc = _subControllers[idx];
            final isTonase = sc.satuanCtrl.text.toLowerCase() == 'ton';
            final calc = sc.toItem();

            return Card(
              margin: const EdgeInsets.only(bottom: 16),
              elevation: 2,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('BAGIAN ${idx + 1}: ${sc.subJudulCtrl.text}',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1B5E20))),
                        if (_subControllers.length > 1 &&
                            _selectedKategori?.template ==
                                JenisTemplate.multiSubTarget)
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () =>
                                setState(() => _subControllers.removeAt(idx)),
                          )
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: TextFormField(
                            controller: sc.subJudulCtrl,
                            onChanged: (_) => setState(() {}),
                            decoration: const InputDecoration(
                                labelText: 'Sub Pekerjaan',
                                border: OutlineInputBorder()),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextFormField(
                            controller: sc.satuanCtrl,
                            onChanged: (_) => setState(() {}),
                            decoration: const InputDecoration(
                                labelText: 'Satuan',
                                border: OutlineInputBorder()),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: sc.periodeCtrl,
                            decoration: const InputDecoration(
                                labelText: 'Bln (Des / NOV-DES)',
                                border: OutlineInputBorder()),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextFormField(
                            controller: sc.ketHariCtrl,
                            decoration: const InputDecoration(
                                labelText: 'Ket Tgl (opsional)',
                                border: OutlineInputBorder()),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: sc.targetBulanCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            onChanged: (_) => setState(() {}),
                            decoration: const InputDecoration(
                                labelText: 'Target Bulan',
                                border: OutlineInputBorder()),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextFormField(
                            controller: sc.hkEfektifCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            onChanged: (_) => setState(() {}),
                            decoration: const InputDecoration(
                                labelText: 'HK Efektif',
                                border: OutlineInputBorder()),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: sc.targetShiCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            onChanged: (_) => setState(() {}),
                            decoration: const InputDecoration(
                                labelText: 'Target SHI',
                                border: OutlineInputBorder()),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextFormField(
                            controller: sc.sisaHariCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            onChanged: (_) => setState(() {}),
                            decoration: const InputDecoration(
                                labelText: 'Sisa Hari',
                                border: OutlineInputBorder()),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: sc.actualHiCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            onChanged: (val) {
                              final hi = double.tryParse(
                                      val.replaceAll(',', '.')) ??
                                  0;
                              final newShi = sc.prevActualShi + hi;
                              sc.actualShiCtrl.text = _cleanNum(newShi);
                              setState(() {});
                            },
                            decoration: InputDecoration(
                              labelText: 'Actual HI (Hari Ini)',
                              helperText:
                                  'SHI Kemarin: ${WaFormatterService.fmtNum(sc.prevActualShi)}',
                              border: const OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextFormField(
                            controller: sc.actualShiCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            onChanged: (_) => setState(() {}),
                            decoration: const InputDecoration(
                              labelText: 'Actual SHI (Otomatis)',
                              helperText: 'Bisa diedit manual',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (isTonase) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: sc.bjrCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                      decimal: true),
                              onChanged: (_) => setState(() {}),
                              decoration: const InputDecoration(
                                  labelText: 'BJR',
                                  border: OutlineInputBorder()),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextFormField(
                              controller: sc.jjgHiCtrl,
                              keyboardType: TextInputType.number,
                              onChanged: (val) {
                                final jHi = int.tryParse(val) ?? 0;
                                sc.jjgShiCtrl.text =
                                    (sc.prevJjgShi + jHi).toString();
                                setState(() {});
                              },
                              decoration: const InputDecoration(
                                  labelText: 'Jjg HI',
                                  border: OutlineInputBorder()),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextFormField(
                              controller: sc.jjgShiCtrl,
                              keyboardType: TextInputType.number,
                              onChanged: (_) => setState(() {}),
                              decoration: const InputDecoration(
                                  labelText: 'Jjg SHI (Auto)',
                                  border: OutlineInputBorder()),
                            ),
                          ),
                        ],
                      )
                    ],

                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0FDF4),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFBBF7D0)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('HASIL RUMUS OTOMATIS:',
                              style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF166534))),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 14,
                            runSpacing: 4,
                            children: [
                              Text(
                                'Target/Hari: ${WaFormatterService.fmtNum(calc.targetPerHari)} ${calc.satuan}',
                                style: const TextStyle(fontSize: 12),
                              ),
                              Text(
                                'Achievement: ${WaFormatterService.fmtNum(calc.achievement, maxDec: 1)}%',
                                style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF15803D)),
                              ),
                              Text(
                                'Sisa Target: ${WaFormatterService.fmtNum(calc.sisaTarget)} ${calc.satuan}',
                                style: const TextStyle(fontSize: 12),
                              ),
                              Text(
                                'Target Actual/Hari: ${WaFormatterService.fmtNum(calc.targetActualPerHari)} ${calc.satuan}/HK',
                                style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ],
                      ),
                    )
                  ],
                ),
              ),
            );
          }),

          if (_selectedKategori?.template == JenisTemplate.multiSubTarget)
            OutlinedButton.icon(
              onPressed: () {
                setState(() {
                  _subControllers.add(_SubFormController(
                    subJudul: 'Sub Pekerjaan Baru',
                    satuan: _selectedKategori!.defaultSatuan,
                  ));
                });
              },
              icon: const Icon(Icons.add),
              label: const Text('Tambah Sub Pekerjaan (misal: Semprot CPT)'),
            ),

          const SizedBox(height: 12),
          TextFormField(
            controller: _catatanCtrl,
            decoration: const InputDecoration(
              labelText: 'Catatan Tambahan (Opsional)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: _simpan,
            icon: const Icon(Icons.save),
            label: const Text('SIMPAN REALISASI',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1B5E20),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          )
        ],
      ),
    );
  }
}

class _SubFormController {
  final double prevActualShi;
  final int prevJjgShi;
  final TextEditingController subJudulCtrl;
  final TextEditingController periodeCtrl;
  final TextEditingController ketHariCtrl;
  final TextEditingController satuanCtrl;
  final TextEditingController targetBulanCtrl;
  final TextEditingController hkEfektifCtrl;
  final TextEditingController targetShiCtrl;
  final TextEditingController actualHiCtrl;
  final TextEditingController actualShiCtrl;
  final TextEditingController sisaHariCtrl;
  final TextEditingController bjrCtrl;
  final TextEditingController jjgHiCtrl;
  final TextEditingController jjgShiCtrl;

  _SubFormController({
    this.prevActualShi = 0,
    this.prevJjgShi = 0,
    String subJudul = '',
    String periode = 'Des',
    String ketHari = '',
    String satuan = 'Ha',
    String targetBulan = '0',
    String hkEfektif = '1',
    String targetShi = '0',
    String actualHi = '0',
    String? actualShi,
    String sisaHari = '0',
    String bjr = '0',
    String jjgHi = '0',
    String? jjgShi,
  })  : subJudulCtrl = TextEditingController(text: subJudul),
        periodeCtrl = TextEditingController(text: periode),
        ketHariCtrl = TextEditingController(text: ketHari),
        satuanCtrl = TextEditingController(text: satuan),
        targetBulanCtrl = TextEditingController(text: targetBulan),
        hkEfektifCtrl = TextEditingController(text: hkEfektif),
        targetShiCtrl = TextEditingController(text: targetShi),
        actualHiCtrl = TextEditingController(text: actualHi),
        actualShiCtrl = TextEditingController(
            text: actualShi ??
                (prevActualShi == prevActualShi.roundToDouble()
                    ? prevActualShi.toInt().toString()
                    : prevActualShi.toStringAsFixed(2))),
        sisaHariCtrl = TextEditingController(text: sisaHari),
        bjrCtrl = TextEditingController(text: bjr),
        jjgHiCtrl = TextEditingController(text: jjgHi),
        jjgShiCtrl =
            TextEditingController(text: jjgShi ?? prevJjgShi.toString());

  factory _SubFormController.fromExisting(SubRealisasiItem item) {
    final baseShi = (item.actualShi - item.actualHi) < 0
        ? 0.0
        : (item.actualShi - item.actualHi);
    final baseJjg = ((item.jjgShi ?? 0) - (item.jjgHi ?? 0)) < 0
        ? 0
        : ((item.jjgShi ?? 0) - (item.jjgHi ?? 0));
    return _SubFormController(
      prevActualShi: baseShi,
      prevJjgShi: baseJjg,
      subJudul: item.subJudul,
      periode: item.periodeLabel,
      ketHari: item.ketHari,
      satuan: item.satuan,
      targetBulan: item.targetBulan.toString(),
      hkEfektif: item.hariKerjaEfektif.toString(),
      targetShi: item.targetShi.toString(),
      actualHi: item.actualHi.toString(),
      actualShi: item.actualShi.toString(),
      sisaHari: item.sisaHari.toString(),
      bjr: (item.bjr ?? 0).toString(),
      jjgHi: (item.jjgHi ?? 0).toString(),
      jjgShi: (item.jjgShi ?? 0).toString(),
    );
  }

  double _p(String v) => double.tryParse(v.replaceAll(',', '.')) ?? 0;

  SubRealisasiItem toItem() {
    final tb = _p(targetBulanCtrl.text);
    final hk = _p(hkEfektifCtrl.text);
    return SubRealisasiItem(
      subJudul: subJudulCtrl.text.trim(),
      periodeLabel: periodeCtrl.text.trim(),
      ketHari: ketHariCtrl.text.trim(),
      satuan: satuanCtrl.text.trim(),
      targetBulan: tb,
      hariKerjaEfektif: hk,
      targetPerHari: hk > 0 ? tb / hk : 0,
      targetShi: _p(targetShiCtrl.text),
      actualHi: _p(actualHiCtrl.text),
      actualShi: _p(actualShiCtrl.text),
      sisaHari: _p(sisaHariCtrl.text),
      bjr: _p(bjrCtrl.text),
      jjgHi: int.tryParse(jjgHiCtrl.text) ?? 0,
      jjgShi: int.tryParse(jjgShiCtrl.text) ?? 0,
    );
  }
} 
