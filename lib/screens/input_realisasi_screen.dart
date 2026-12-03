import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/ops_models.dart';
import '../services/storage_service.dart';
import '../services/wa_formatter_service.dart';

class InputRealisasiScreen extends StatefulWidget {
  final RealisasiLaporan? existing;
  final RealisasiLaporan? continueFrom;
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
  List<BlokMasterConfig> _blokMasterList = [];
  List<String> _pemanenMasterList = [];

  // Controller Mode Target & Auto-SHI
  final List<_SubFormController> _subControllers = [];
  bool _isContinuedMode = false;

  // Controller Mode LHP Panen
  final List<_BlokLhpForm> _lhpBlokForms = [];

  // Controller Mode Restan & Panen
  final TextEditingController _resKmrnJjgCtrl = TextEditingController(text: '0');
  final TextEditingController _resKmrnKgCtrl = TextEditingController(text: '0');
  final TextEditingController _resPanenJjgCtrl = TextEditingController(text: '0');
  final TextEditingController _resPanenKgCtrl = TextEditingController(text: '0');
  final TextEditingController _resBrondolCtrl = TextEditingController(text: '0');

  List<RestanBlokEntry> _baseBlokRestan = [];
  List<RestanBlokEntry> _baseTerminalRestan = [];
  final List<_RestanRowForm> _kirimForms = [];
  final List<_RestanRowForm> _blokRestanForms = [];
  final List<_RestanRowForm> _terminalRestanForms = [];

  @override
  void initState() {
    super.initState();
    _initMaster();
  }

  Future<void> _initMaster() async {
    final kops = await StorageService.getKoperasiList();
    final mands = await StorageService.getMandorList();
    final kats = await StorageService.getKategoriList();
    final bloks = await StorageService.getBlokMasterList();
    final pems = await StorageService.getPemanenList();

    setState(() {
      _koperasiList = kops;
      _mandorList = mands;
      _kategoriList = kats;
      _blokMasterList = bloks;
      _pemanenMasterList = pems;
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
      });

      if (ex.jenisTemplate == JenisTemplate.lhpPanen) {
        _loadLhpFromExisting(ex);
      } else if (ex.jenisTemplate == JenisTemplate.restanPanen) {
        _loadRestanFromExisting(ex);
      } else {
        setState(() {
          _subControllers.clear();
          for (final item in ex.items) {
            _subControllers.add(_SubFormController.fromExisting(item));
          }
        });
      }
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
      if (prev.jenisTemplate == JenisTemplate.lhpPanen) {
        _initDefaultLhp();
      } else if (prev.jenisTemplate == JenisTemplate.restanPanen) {
        await _initAutoRestan();
      } else {
        _applyContinuedFrom(prev);
      }
    } else {
      _selectedKoperasi = kops.first;
      _selectedMandor = mands.first;
      await _loadDefaultOrPrevious(kats.first);
    }
  }

  Future<void> _loadDefaultOrPrevious(KategoriPekerjaanConfig kat) async {
    setState(() {
      _selectedKategori = kat;
      _namaAktivitasCtrl.text = kat.nama;
    });

    if (kat.template == JenisTemplate.lhpPanen) {
      _initDefaultLhp();
      return;
    }

    if (kat.template == JenisTemplate.restanPanen) {
      await _initAutoRestan();
      return;
    }

    final latest = await StorageService.getLatestLaporan(
      kategoriId: kat.id,
      koperasi: _selectedKoperasi,
      mandor: _selectedMandor,
    );

    if (latest != null && widget.existing == null) {
      setState(() => _namaAktivitasCtrl.text = latest.namaAktivitas);
      _applyContinuedFrom(latest);
      return;
    }

    setState(() {
      _isContinuedMode = false;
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

  void _initDefaultLhp() {
    final defaultBlok =
        _blokMasterList.isNotEmpty ? _blokMasterList.first.kodeBlok : 'E006A';
    final defaultPem =
        _pemanenMasterList.isNotEmpty ? _pemanenMasterList.first : 'Arnoldus';
    setState(() {
      _isContinuedMode = false;
      _lhpBlokForms.clear();
      _lhpBlokForms.add(_BlokLhpForm(
        kodeBlok: defaultBlok,
        isScout: false,
        pemanenForms: [_PemanenForm(nama: defaultPem)],
      ));
    });
  }

  void _loadLhpFromExisting(RealisasiLaporan ex) {
    setState(() {
      _lhpBlokForms.clear();
      for (final b in ex.blokLhpList) {
        _lhpBlokForms.add(_BlokLhpForm(
          kodeBlok: b.kodeBlok,
          isScout: b.isScoutHarvesting,
          pemanenForms: b.pemanenList
              .map((p) => _PemanenForm(
                    nama: p.nama,
                    jjg: p.jjg.toString(),
                    ha: _cleanNum(p.ha),
                    brndl: _cleanNum(p.brndl),
                  ))
              .toList(),
        ));
      }
    });
  }

  void _loadRestanFromExisting(RealisasiLaporan ex) {
    final r = ex.restanData ?? RestanData();
    setState(() {
      _resKmrnJjgCtrl.text = r.restanKmrnJjg.toString();
      _resKmrnKgCtrl.text = _cleanNum(r.restanKmrnKg);
      _resPanenJjgCtrl.text = r.panenHiJjg.toString();
      _resPanenKgCtrl.text = _cleanNum(r.panenHiKg);
      _resBrondolCtrl.text = _cleanNum(r.brondolKg);

      _kirimForms.clear();
      for (final k in r.kirimList) {
        _kirimForms.add(_RestanRowForm(
            blok: k.blok, jjg: k.jjg.toString(), kg: _cleanNum(k.kg)));
      }

      _blokRestanForms.clear();
      for (final b in r.blokRestanList) {
        _blokRestanForms.add(_RestanRowForm(
            blok: b.blok, jjg: b.jjg.toString(), kg: _cleanNum(b.kg)));
      }

      _terminalRestanForms.clear();
      for (final t in r.terminalRestanList) {
        _terminalRestanForms.add(_RestanRowForm(
            blok: t.blok, jjg: t.jjg.toString(), kg: _cleanNum(t.kg)));
      }
    });
  }

  // Tarik Otomatis Restan Kemarin + Panen LHP Hari Ini per Blok & BJR
  Future<void> _initAutoRestan() async {
    final prevRestan =
        await StorageService.getLatestRestanByKoperasi(_selectedKoperasi);
    final latestLhp =
        await StorageService.getLatestLhpByKoperasi(_selectedKoperasi);

    int kmrnJjg = 0;
    double kmrnKg = 0;
    final Map<String, RestanBlokEntry> blokMap = {};
    final List<RestanBlokEntry> terminalList = [];

    if (prevRestan != null && prevRestan.restanData != null) {
      final pr = prevRestan.restanData!;
      kmrnJjg = pr.restanHiJjg;
      kmrnKg = pr.restanHiKg;
      for (final b in pr.blokRestanList) {
        final key = b.blok.trim();
        final bjr = StorageService.getBjrForBlok(_blokMasterList, key);
        final kgVal = b.kg > 0 ? b.kg : (b.jjg * bjr);
        blokMap[key] = RestanBlokEntry(blok: key, jjg: b.jjg, kg: kgVal);
      }
      for (final t in pr.terminalRestanList) {
        terminalList.add(RestanBlokEntry(blok: t.blok, jjg: t.jjg, kg: t.kg));
      }
    }

    int panenJjg = 0;
    double panenKg = 0;
    double brondol = 0;

    if (latestLhp != null) {
      for (final b in latestLhp.blokLhpList) {
        final key = b.kodeBlok.trim();
        final bjr = StorageService.getBjrForBlok(_blokMasterList, key);
        final bJjg = b.totalJjg;
        final bKg = double.parse((bJjg * bjr).toStringAsFixed(0));

        panenJjg += bJjg;
        panenKg += bKg;
        brondol += b.totalBrndl;

        if (blokMap.containsKey(key)) {
          final old = blokMap[key]!;
          blokMap[key] = RestanBlokEntry(
            blok: key,
            jjg: old.jjg + bJjg,
            kg: old.kg + bKg,
          );
        } else {
          blokMap[key] = RestanBlokEntry(blok: key, jjg: bJjg, kg: bKg);
        }
      }
    }

    setState(() {
      _isContinuedMode = (prevRestan != null || latestLhp != null);
      _resKmrnJjgCtrl.text = kmrnJjg.toString();
      _resKmrnKgCtrl.text = _cleanNum(kmrnKg);
      _resPanenJjgCtrl.text = panenJjg.toString();
      _resPanenKgCtrl.text = _cleanNum(panenKg);
      _resBrondolCtrl.text = _cleanNum(brondol);

      _baseBlokRestan = blokMap.values.toList();
      _baseTerminalRestan = terminalList;
      _kirimForms.clear();
      _recalculateBlokRestanAfterShipment();
    });
  }

  // POTONG OTOMATIS JANJANG & KG BLOK RESTAN SAAT ADA KIRIMAN
  void _recalculateBlokRestanAfterShipment() {
    final Map<String, int> kirimPerBlok = {};
    for (final k in _kirimForms) {
      final key = k.blok.replaceAll('.', '').toUpperCase().trim();
      final j = int.tryParse(k.jjgCtrl.text) ?? 0;
      kirimPerBlok[key] = (kirimPerBlok[key] ?? 0) + j;
    }

    _blokRestanForms.clear();
    for (final base in _baseBlokRestan) {
      final key = base.blok.replaceAll('.', '').toUpperCase().trim();
      final sent = kirimPerBlok[key] ?? 0;
      final sisaJjg = base.jjg - sent;
      if (sisaJjg > 0) {
        final bjr = StorageService.getBjrForBlok(_blokMasterList, base.blok);
        final sisaKg = (base.jjg > 0 && base.kg > 0)
            ? (base.kg * (sisaJjg / base.jjg))
            : (sisaJjg * bjr);
        _blokRestanForms.add(_RestanRowForm(
          blok: base.blok,
          jjg: sisaJjg.toString(),
          kg: sisaKg.round().toString(),
        ));
        // Kurangi jatah kiriman yang sudah dipakai
        if (sent > 0) {
          final sisaSent = sent - base.jjg;
          kirimPerBlok[key] = sisaSent > 0 ? sisaSent : 0;
        }
      } else if (sent > 0) {
        final sisaSent = sent - base.jjg;
        kirimPerBlok[key] = sisaSent > 0 ? sisaSent : 0;
      }
    }

    _terminalRestanForms.clear();
    for (final baseT in _baseTerminalRestan) {
      final key = baseT.blok.replaceAll('.', '').toUpperCase().trim();
      final sent = kirimPerBlok[key] ?? 0;
      final sisaJjg = baseT.jjg - sent;
      if (sisaJjg > 0) {
        final bjr = StorageService.getBjrForBlok(_blokMasterList, baseT.blok);
        final sisaKg = (baseT.jjg > 0 && baseT.kg > 0)
            ? (baseT.kg * (sisaJjg / baseT.jjg))
            : (sisaJjg * bjr);
        _terminalRestanForms.add(_RestanRowForm(
          blok: baseT.blok,
          jjg: sisaJjg.toString(),
          kg: sisaKg.round().toString(),
        ));
      }
    }
  }
    void _applyContinuedFrom(RealisasiLaporan prev) {
    setState(() {
      _isContinuedMode = true;
      _subControllers.clear();
      for (final item in prev.items) {
        final nextTargetShi = item.targetShi + item.targetPerHari;
        final double nextSisaHari =
            (item.sisaHari - 1) < 0 ? 0.0 : (item.sisaHari - 1);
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

  RestanData _buildCurrentRestanData() {
    return RestanData(
      restanKmrnJjg: int.tryParse(_resKmrnJjgCtrl.text) ?? 0,
      restanKmrnKg:
          double.tryParse(_resKmrnKgCtrl.text.replaceAll(',', '.')) ?? 0,
      panenHiJjg: int.tryParse(_resPanenJjgCtrl.text) ?? 0,
      panenHiKg:
          double.tryParse(_resPanenKgCtrl.text.replaceAll(',', '.')) ?? 0,
      brondolKg:
          double.tryParse(_resBrondolCtrl.text.replaceAll(',', '.')) ?? 0,
      kirimList: _kirimForms.map((e) => e.toEntry()).toList(),
      blokRestanList: _blokRestanForms.map((e) => e.toEntry()).toList(),
      terminalRestanList: _terminalRestanForms.map((e) => e.toEntry()).toList(),
    );
  }

  Future<void> _simpan() async {
    if (_selectedKategori == null) return;
    final tpl = _selectedKategori!.template;

    final items = (tpl == JenisTemplate.lhpPanen ||
            tpl == JenisTemplate.restanPanen)
        ? <SubRealisasiItem>[]
        : _subControllers.map((c) => c.toItem()).toList();

    final blokLhp = tpl == JenisTemplate.lhpPanen
        ? _lhpBlokForms.map((b) => b.toBlokLhp()).toList()
        : <BlokLhpItem>[];

    final restanData =
        tpl == JenisTemplate.restanPanen ? _buildCurrentRestanData() : null;

    final laporan = RealisasiLaporan(
      id: widget.existing?.id ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      tanggal: _tanggal,
      koperasi: _selectedKoperasi,
      mandor: _selectedMandor,
      kategoriId: _selectedKategori!.id,
      namaAktivitas: _namaAktivitasCtrl.text.trim(),
      jenisTemplate: tpl,
      items: items,
      blokLhpList: blokLhp,
      restanData: restanData,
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

    final tpl = _selectedKategori!.template;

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

          if (tpl != JenisTemplate.lhpPanen &&
              tpl != JenisTemplate.restanPanen) ...[
            DropdownButtonFormField<String>(
              value:
                  _mandorList.contains(_selectedMandor) ? _selectedMandor : null,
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
          ],

          // TAMPILKAN FORM SESUAI JENIS TEMPLATE
          if (tpl == JenisTemplate.lhpPanen)
            _buildLhpFormSection()
          else if (tpl == JenisTemplate.restanPanen)
            _buildRestanFormSection()
          else
            _buildTargetFormSection(),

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
            label: const Text('SIMPAN LAPORAN',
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
    // =========================================================
  // WIDGET FORM 4: LAPORAN HARIAN PANEN (LHP) PER BLOK & PEMANEN
  // =========================================================
  Widget _buildLhpFormSection() {
    final blokNames = _blokMasterList.map((e) => e.kodeBlok).toList();
    int grandJjg = 0;
    double grandBrndl = 0;
    int grandHk = 0;
    double grandEstKg = 0;

    for (final b in _lhpBlokForms) {
      final item = b.toBlokLhp();
      final bjr = StorageService.getBjrForBlok(_blokMasterList, b.kodeBlok);
      grandJjg += item.totalJjg;
      grandBrndl += item.totalBrndl;
      grandHk += item.totalHk;
      grandEstKg += item.totalJjg * bjr;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: const Color(0xFFDCFCE7),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFF16A34A)),
          ),
          child: Text(
            'TOTAL LHP: $grandJjg Jjg \vert{} Est.${grandEstKg.round()} kg | Brndl: ${WaFormatterService.fmtNum(grandBrndl)} kg \vert{} HK:$grandHk',
            style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 12,
                color: Color(0xFF14532D)),
          ),
        ),
        ...List.generate(_lhpBlokForms.length, (bIdx) {
          final bf = _lhpBlokForms[bIdx];
          final bjr = StorageService.getBjrForBlok(_blokMasterList, bf.kodeBlok);
          final blokCalc = bf.toBlokLhp();
          final estKgBlok = (blokCalc.totalJjg * bjr).round();

          return Card(
            margin: const EdgeInsets.only(bottom: 14),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: DropdownButtonFormField<String>(
                          value: blokNames.contains(bf.kodeBlok)
                              ? bf.kodeBlok
                              : null,
                          decoration: InputDecoration(
                            labelText: 'Blok (BJR ${bjr.toStringAsFixed(2)})',
                            border: const OutlineInputBorder(),
                          ),
                          items: blokNames
                              .map((e) =>
                                  DropdownMenuItem(value: e, child: Text(e)))
                              .toList(),
                          onChanged: (v) => setState(() => bf.kodeBlok = v!),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 2,
                        child: CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Scout',
                              style: TextStyle(fontSize: 12)),
                          value: bf.isScout,
                          onChanged: (v) =>
                              setState(() => bf.isScout = v ?? false),
                        ),
                      ),
                      if (_lhpBlokForms.length > 1)
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () =>
                              setState(() => _lhpBlokForms.removeAt(bIdx)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Rekap Blok: ${blokCalc.totalJjg} Jjg (~$estKgBlok kg) • HK: ${blokCalc.totalHk} • Ha: ${WaFormatterService.fmtNum(blokCalc.totalHa)}',
                    style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF15803D)),
                  ),
                  const Divider(),
                  ...List.generate(bf.pemanenForms.length, (pIdx) {
                    final pf = bf.pemanenForms[pIdx];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Expanded(
                            flex: 3,
                            child: DropdownButtonFormField<String>(
                              value: _pemanenMasterList.contains(pf.nama)
                                  ? pf.nama
                                  : null,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: 'Pemanen ${pIdx + 1}',
                                border: const OutlineInputBorder(),
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 8),
                              ),
                              items: _pemanenMasterList
                                  .map((e) => DropdownMenuItem(
                                      value: e,
                                      child: Text(e,
                                          style:
                                              const TextStyle(fontSize: 12))))
                                  .toList(),
                              onChanged: (v) => setState(() => pf.nama = v!),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            flex: 2,
                            child: TextFormField(
                              controller: pf.jjgCtrl,
                              keyboardType: TextInputType.number,
                              onChanged: (_) => setState(() {}),
                              decoration: const InputDecoration(
                                labelText: 'Jjg',
                                border: OutlineInputBorder(),
                                contentPadding: EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 8),
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            flex: 2,
                            child: TextFormField(
                              controller: pf.haCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                      decimal: true),
                              onChanged: (_) => setState(() {}),
                              decoration: const InputDecoration(
                                labelText: 'Ha',
                                border: OutlineInputBorder(),
                                contentPadding: EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 8),
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            flex: 2,
                            child: TextFormField(
                              controller: pf.brndlCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                      decimal: true),
                              onChanged: (_) => setState(() {}),
                              decoration: const InputDecoration(
                                labelText: 'Brdl',
                                border: OutlineInputBorder(),
                                contentPadding: EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 8),
                              ),
                            ),
                          ),
                          if (bf.pemanenForms.length > 1)
                            InkWell(
                              onTap: () => setState(
                                  () => bf.pemanenForms.removeAt(pIdx)),
                              child: const Padding(
                                padding: EdgeInsets.only(left: 4),
                                child: Icon(Icons.close,
                                    color: Colors.red, size: 18),
                              ),
                            )
                        ],
                      ),
                    );
                  }),
                  TextButton.icon(
                    onPressed: () {
                      setState(() {
                        bf.pemanenForms.add(_PemanenForm(
                          nama: _pemanenMasterList.isNotEmpty
                              ? _pemanenMasterList.first
                              : 'Pemanen',
                        ));
                      });
                    },
                    icon: const Icon(Icons.person_add, size: 16),
                    label: const Text('Tambah Pemanen di Blok Ini',
                        style: TextStyle(fontSize: 12)),
                  ),
                ],
              ),
            ),
          );
        }),
        OutlinedButton.icon(
          onPressed: () {
            setState(() {
              _lhpBlokForms.add(_BlokLhpForm(
                kodeBlok: blokNames.isNotEmpty ? blokNames.first : 'E006A',
                isScout: false,
                pemanenForms: [
                  _PemanenForm(
                      nama: _pemanenMasterList.isNotEmpty
                          ? _pemanenMasterList.first
                          : 'Arnoldus')
                ],
              ));
            });
          },
          icon: const Icon(Icons.add_box_outlined),
          label: const Text('Tambah Blok Panen'),
        ),
      ],
    );
  }
    // =========================================================
  // WIDGET FORM 5: RESTAN DAN PANEN (AUTO POTONG PER BLOK)
  // =========================================================
  Widget _buildRestanFormSection() {
    final blokNames = _blokMasterList.map((e) => e.kodeBlok).toList();
    final calc = _buildCurrentRestanData();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _initAutoRestan,
            icon: const Icon(Icons.sync),
            label: const Text('Tarik Ulang dari LHP Hari Ini & Restan Kemarin'),
          ),
        ),
        const SizedBox(height: 10),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('RINGKASAN RESTAN & PANEN',
                    style: TextStyle(
                        fontWeight: FontWeight.bold, color: Color(0xFF1B5E20))),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _resKmrnJjgCtrl,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                            labelText: 'Restan Kmrn (Jjg)',
                            border: OutlineInputBorder()),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        controller: _resKmrnKgCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                            labelText: 'Restan Kmrn (Kg)',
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
                        controller: _resPanenJjgCtrl,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                            labelText: 'Panen HI (Jjg)',
                            border: OutlineInputBorder()),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        controller: _resPanenKgCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                            labelText: 'Panen HI (Kg)',
                            border: OutlineInputBorder()),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _resBrondolCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                      labelText: 'Brondolan (Kg)',
                      border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0FDF4),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFF16A34A)),
                  ),
                  child: Text(
                    'Kirim HI: ${calc.totalKirimJjg} jjg (${WaFormatterService.fmtNum(calc.totalKirimKg)} kg)\n'
                    'Restan HI (Otomatis): ${calc.restanHiJjg} jjg (${WaFormatterService.fmtNum(calc.restanHiKg)} kg)',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                        color: Color(0xFF14532D)),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),

        _buildRestanListCard(
          title: 'KIRIM HI (Otomatis Potong Blok Restan)',
          rows: _kirimForms,
          blokNames: blokNames,
          onAdd: () {
            final defBlok =
                blokNames.isNotEmpty ? blokNames.first : 'E.0010A';
            setState(() {
              _kirimForms.add(_RestanRowForm(blok: defBlok, jjg: '0', kg: '0'));
            });
          },
          onChangedRow: (row) {
            final j = int.tryParse(row.jjgCtrl.text) ?? 0;
            final bjr = StorageService.getBjrForBlok(_blokMasterList, row.blok);
            row.kgCtrl.text = (j * bjr).round().toString();
            setState(() {
              _recalculateBlokRestanAfterShipment();
            });
          },
          onRemoveRow: (idx) {
            setState(() {
              _kirimForms.removeAt(idx);
              _recalculateBlokRestanAfterShipment();
            });
          },
        ),

        _buildRestanListCard(
          title: '√ BLOK RESTAN (TPH)',
          rows: _blokRestanForms,
          blokNames: blokNames,
          onAdd: () {
            final defBlok =
                blokNames.isNotEmpty ? blokNames.first : 'E.0010A';
            setState(() {
              _blokRestanForms
                  .add(_RestanRowForm(blok: defBlok, jjg: '0', kg: '0'));
            });
          },
          onChangedRow: (row) {
            final j = int.tryParse(row.jjgCtrl.text) ?? 0;
            final bjr = StorageService.getBjrForBlok(_blokMasterList, row.blok);
            row.kgCtrl.text = (j * bjr).round().toString();
            setState(() {});
          },
          onRemoveRow: (idx) => setState(() => _blokRestanForms.removeAt(idx)),
        ),

        _buildRestanListCard(
          title: '√ RESTAN TERMINAL',
          rows: _terminalRestanForms,
          blokNames: blokNames,
          onAdd: () {
            final defBlok =
                blokNames.isNotEmpty ? blokNames.first : 'E0018A';
            setState(() {
              _terminalRestanForms
                  .add(_RestanRowForm(blok: defBlok, jjg: '0', kg: '0'));
            });
          },
          onChangedRow: (row) {
            final j = int.tryParse(row.jjgCtrl.text) ?? 0;
            final bjr = StorageService.getBjrForBlok(_blokMasterList, row.blok);
            row.kgCtrl.text = (j * bjr).round().toString();
            setState(() {});
          },
          onRemoveRow: (idx) =>
              setState(() => _terminalRestanForms.removeAt(idx)),
        ),
      ],
    );
  }

  Widget _buildRestanListCard({
    required String title,
    required List<_RestanRowForm> rows,
    required List<String> blokNames,
    required VoidCallback onAdd,
    required Function(_RestanRowForm) onChangedRow,
    required Function(int) onRemoveRow,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: Color(0xFF1B5E20))),
            const SizedBox(height: 8),
            ...List.generate(rows.length, (i) {
              final r = rows[i];
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: DropdownButtonFormField<String>(
                        value: blokNames.contains(r.blok) ? r.blok : null,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Blok',
                          border: OutlineInputBorder(),
                          contentPadding:
                              EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                        ),
                        items: blokNames
                            .map((e) => DropdownMenuItem(
                                value: e,
                                child: Text(e,
                                    style: const TextStyle(fontSize: 12))))
                            .toList(),
                        onChanged: (v) {
                          r.blok = v!;
                          onChangedRow(r);
                        },
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: r.jjgCtrl,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => onChangedRow(r),
                        decoration: const InputDecoration(
                          labelText: 'Jjg',
                          border: OutlineInputBorder(),
                          contentPadding:
                              EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: r.kgCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          labelText: 'Est Kg',
                          border: OutlineInputBorder(),
                          contentPadding:
                              EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                        ),
                      ),
                    ),
                    IconButton(
                      icon:
                          const Icon(Icons.delete, color: Colors.red, size: 20),
                      onPressed: () => onRemoveRow(i),
                    ),
                  ],
                ),
              );
            }),
            TextButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Tambah Baris Blok',
                  style: TextStyle(fontSize: 12)),
            ),
          ],
        ),
      ),
    );
  }
    // =========================================================
  // WIDGET FORM 1-3: TARGET & AUTO-SHI (PANEN / PUPUK / CHEMIS)
  // =========================================================
  Widget _buildTargetFormSection() {
    return Column(
      children: [
        ...List.generate(_subControllers.length, (idx) {
          final sc = _subControllers[idx];
          final isTonase = sc.satuanCtrl.text.toLowerCase() == 'ton';
          final calc = sc.toItem();

          return Card(
            margin: const EdgeInsets.only(bottom: 16),
            elevation: 2,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
                                labelText: 'BJR', border: OutlineInputBorder()),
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
                    child: Wrap(
                      spacing: 14,
                      runSpacing: 4,
                      children: [
                        Text(
                            'Target/Hari: ${WaFormatterService.fmtNum(calc.targetPerHari)} ${calc.satuan}',
                            style: const TextStyle(fontSize: 12)),
                        Text(
                            'Achievement: ${WaFormatterService.fmtNum(calc.achievement, maxDec: 1)}%',
                            style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF15803D))),
                        Text(
                            'Sisa Target: ${WaFormatterService.fmtNum(calc.sisaTarget)} ${calc.satuan}',
                            style: const TextStyle(fontSize: 12)),
                        Text(
                            'Target Actual/Hari: ${WaFormatterService.fmtNum(calc.targetActualPerHari)} ${calc.satuan}/HK',
                            style: const TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w600)),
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
            label: const Text('Tambah Sub Pekerjaan'),
          ),
      ],
    );
  }
}

class _BlokLhpForm {
  String kodeBlok;
  bool isScout;
  List<_PemanenForm> pemanenForms;

  _BlokLhpForm({
    required this.kodeBlok,
    this.isScout = false,
    required this.pemanenForms,
  });

  BlokLhpItem toBlokLhp() => BlokLhpItem(
        kodeBlok: kodeBlok,
        isScoutHarvesting: isScout,
        pemanenList: pemanenForms.map((e) => e.toItem()).toList(),
      );
}

class _PemanenForm {
  String nama;
  final TextEditingController jjgCtrl;
  final TextEditingController haCtrl;
  final TextEditingController brndlCtrl;

  _PemanenForm({
    required this.nama,
    String jjg = '0',
    String ha = '0',
    String brndl = '0',
  })  : jjgCtrl = TextEditingController(text: jjg),
        haCtrl = TextEditingController(text: ha),
        brndlCtrl = TextEditingController(text: brndl);

  PemanenLhpItem toItem() => PemanenLhpItem(
        nama: nama,
        jjg: int.tryParse(jjgCtrl.text) ?? 0,
        ha: double.tryParse(haCtrl.text.replaceAll(',', '.')) ?? 0,
        brndl: double.tryParse(brndlCtrl.text.replaceAll(',', '.')) ?? 0,
      );
}

class _RestanRowForm {
  String blok;
  final TextEditingController jjgCtrl;
  final TextEditingController kgCtrl;

  _RestanRowForm({
    required this.blok,
    String jjg = '0',
    String kg = '0',
  })  : jjgCtrl = TextEditingController(text: jjg),
        kgCtrl = TextEditingController(text: kg);

  RestanBlokEntry toEntry() => RestanBlokEntry(
        blok: blok,
        jjg: int.tryParse(jjgCtrl.text) ?? 0,
        kg: double.tryParse(kgCtrl.text.replaceAll(',', '.')) ?? 0,
      );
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
