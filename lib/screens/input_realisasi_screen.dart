import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/ops_models.dart';
import '../services/storage_service.dart';

class InputRealisasiScreen extends StatefulWidget {
  final RealisasiLaporan? existing;
  const InputRealisasiScreen({super.key, this.existing});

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

      if (widget.existing != null) {
        final ex = widget.existing!;
        _tanggal = ex.tanggal;
        _selectedKoperasi = ex.koperasi;
        _selectedMandor = ex.mandor;
        _namaAktivitasCtrl.text = ex.namaAktivitas;
        _catatanCtrl.text = ex.catatan;
        _selectedKategori = kats.firstWhere(
          (k) => k.id == ex.kategoriId,
          orElse: () => kats.first,
        );
        for (final item in ex.items) {
          _subControllers.add(_SubFormController.fromItem(item));
        }
      } else {
        _selectedKoperasi = kops.first;
        _selectedMandor = mands.first;
        _onKategoriChanged(kats.first);
      }
    });
  }

  void _onKategoriChanged(KategoriPekerjaanConfig kat) {
    setState(() {
      _selectedKategori = kat;
      _namaAktivitasCtrl.text = kat.nama;
      _subControllers.clear();

      if (kat.template == JenisTemplate.panenDual) {
        _subControllers.add(_SubFormController(
          subJudul: 'HA PANEN',
          satuan: 'Ha',
          targetBulan: '316',
          hkEfektif: '24',
          targetShi: '26',
          actualHi: '0',
          actualShi: '0',
          sisaHari: '23',
        ));
        _subControllers.add(_SubFormController(
          subJudul: 'TONASE PANEN',
          satuan: 'ton',
          targetBulan: '60',
          hkEfektif: '24',
          targetShi: '5',
          actualHi: '0',
          actualShi: '0',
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
        title: Text(widget.existing == null
            ? 'Input Realisasi Harian'
            : 'Edit Realisasi'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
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
              if (val != null) _onKategoriChanged(val);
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
                  onChanged: (v) => setState(() => _selectedKoperasi = v!),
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
            onChanged: (v) => setState(() => _selectedMandor = v!),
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
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText: 'Target Bulan',
                                border: OutlineInputBorder()),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextFormField(
                            controller: sc.hkEfektifCtrl,
                            keyboardType: TextInputType.number,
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
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText: 'Target SHI',
                                border: OutlineInputBorder()),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextFormField(
                            controller: sc.sisaHariCtrl,
                            keyboardType: TextInputType.number,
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
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText: 'Actual HI',
                                border: OutlineInputBorder()),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextFormField(
                            controller: sc.actualShiCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText: 'Actual SHI',
                                border: OutlineInputBorder()),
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
                              keyboardType: TextInputType.number,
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
                              decoration: const InputDecoration(
                                  labelText: 'Jjg SHI',
                                  border: OutlineInputBorder()),
                            ),
                          ),
                        ],
                      )
                    ]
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
    String subJudul = '',
    String periode = 'Des',
    String ketHari = '',
    String satuan = 'Ha',
    String targetBulan = '0',
    String hkEfektif = '1',
    String targetShi = '0',
    String actualHi = '0',
    String actualShi = '0',
    String sisaHari = '0',
    String bjr = '0',
    String jjgHi = '0',
    String jjgShi = '0',
  })  : subJudulCtrl = TextEditingController(text: subJudul),
        periodeCtrl = TextEditingController(text: periode),
        ketHariCtrl = TextEditingController(text: ketHari),
        satuanCtrl = TextEditingController(text: satuan),
        targetBulanCtrl = TextEditingController(text: targetBulan),
        hkEfektifCtrl = TextEditingController(text: hkEfektif),
        targetShiCtrl = TextEditingController(text: targetShi),
        actualHiCtrl = TextEditingController(text: actualHi),
        actualShiCtrl = TextEditingController(text: actualShi),
        sisaHariCtrl = TextEditingController(text: sisaHari),
        bjrCtrl = TextEditingController(text: bjr),
        jjgHiCtrl = TextEditingController(text: jjgHi),
        jjgShiCtrl = TextEditingController(text: jjgShi);

  factory _SubFormController.fromItem(SubRealisasiItem item) =>
      _SubFormController(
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
    
