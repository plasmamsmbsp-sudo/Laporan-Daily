import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../models/ops_models.dart';
import '../services/storage_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  List<BlokMasterConfig> _blokList = [];
  List<String> _pemanenList = [];
  List<String> _mandorList = [];
  List<String> _koperasiList = [];
  List<KategoriPekerjaanConfig> _kategoriList = [];

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 5, vsync: this);
    _load();
  }

  Future<void> _load() async {
    final b = await StorageService.getBlokMasterList();
    final p = await StorageService.getPemanenList();
    final m = await StorageService.getMandorList();
    final k = await StorageService.getKoperasiList();
    final kat = await StorageService.getKategoriList();
    setState(() {
      _blokList = b;
      _pemanenList = p;
      _mandorList = m;
      _koperasiList = k;
      _kategoriList = kat;
    });
  }

  void _blokDialog({int? editIndex}) {
    final existing = editIndex != null ? _blokList[editIndex] : null;
    final kodeCtrl = TextEditingController(text: existing?.kodeBlok ?? '');
    final bjrCtrl = TextEditingController(
        text: existing != null ? existing.bjr.toString() : '9.0');

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(editIndex != null ? 'Edit Blok & BJR' : 'Tambah Blok & BJR'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: kodeCtrl,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'Kode Blok (misal: E006A)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: bjrCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'BJR Blok (kg/jjg)',
                helperText: 'Otomatis menghitung Kg dari Jjg blok ini',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal')),
          ElevatedButton(
            onPressed: () async {
              final kode = kodeCtrl.text.trim();
              final bjr =
                  double.tryParse(bjrCtrl.text.replaceAll(',', '.')) ?? 9.0;
              if (kode.isEmpty) return;

              if (editIndex != null) {
                _blokList[editIndex] =
                    BlokMasterConfig(kodeBlok: kode, bjr: bjr);
              } else {
                _blokList.add(BlokMasterConfig(kodeBlok: kode, bjr: bjr));
              }
              await StorageService.saveBlokMasterList(_blokList);
              setState(() {});
              if (mounted) Navigator.pop(context);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  void _tambahTextDialog(String title, String hint, Function(String) onSave) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: ctrl,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            hintText: hint,
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal')),
          ElevatedButton(
            onPressed: () {
              if (ctrl.text.trim().isNotEmpty) {
                onSave(ctrl.text.trim());
                Navigator.pop(context);
              }
            },
            child: const Text('Simpan'),
          )
        ],
      ),
    );
  }

  void _tambahKategoriDialog() {
    final namaCtrl = TextEditingController();
    final satuanCtrl = TextEditingController(text: 'Ha');
    final subCtrl = TextEditingController();
    JenisTemplate selectedTemplate = JenisTemplate.singleTarget;

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: const Text('Tambah Jenis Pekerjaan'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: namaCtrl,
                  decoration: const InputDecoration(
                      labelText: 'Nama Pekerjaan (misal: Pruning / LHP)',
                      border: OutlineInputBorder()),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<JenisTemplate>(
                  value: selectedTemplate,
                  isExpanded: true,
                  decoration: const InputDecoration(
                      labelText: 'Format Template WA',
                      border: OutlineInputBorder()),
                  items: const [
                    DropdownMenuItem(
                        value: JenisTemplate.singleTarget,
                        child: Text('Format Tunggal (Pemupukan/Pruning)')),
                    DropdownMenuItem(
                        value: JenisTemplate.multiSubTarget,
                        child: Text('Format Multi-Sub (Chemis Gawangan+CPT)')),
                    DropdownMenuItem(
                        value: JenisTemplate.panenDual,
                        child: Text('Format Panen Target (Ha & Tonase)')),
                    DropdownMenuItem(
                        value: JenisTemplate.lhpPanen,
                        child: Text('Format LHP Panen (Per Blok & Pemanen)')),
                    DropdownMenuItem(
                        value: JenisTemplate.restanPanen,
                        child: Text('Format Restan dan Panen')),
                  ],
                  onChanged: (v) => setDlg(() => selectedTemplate = v!),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: satuanCtrl,
                  decoration: const InputDecoration(
                      labelText: 'Satuan Default (Ha / kg / pokok)',
                      border: OutlineInputBorder()),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: subCtrl,
                  decoration: const InputDecoration(
                      labelText: 'Sub-Item Default (pisahkan koma)',
                      border: OutlineInputBorder()),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Batal')),
            ElevatedButton(
              onPressed: () async {
                if (namaCtrl.text.trim().isEmpty) return;
                final subs = subCtrl.text
                    .split(',')
                    .map((e) => e.trim())
                    .where((e) => e.isNotEmpty)
                    .toList();
                _kategoriList.add(KategoriPekerjaanConfig(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  nama: namaCtrl.text.trim(),
                  template: selectedTemplate,
                  defaultSatuan: satuanCtrl.text.trim(),
                  defaultSubItems: subs,
                ));
                await StorageService.saveKategoriList(_kategoriList);
                setState(() {});
                if (mounted) Navigator.pop(ctx);
              },
              child: const Text('Simpan'),
            )
          ],
        ),
      ),
    );
  }
    Future<void> _exportMasterWa() async {
    final payload = await StorageService.exportMasterJson();
    await Share.share(payload);
  }

  void _importMasterDialog() {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Import Master Data dari WA'),
        content: TextField(
          controller: ctrl,
          maxLines: 5,
          decoration: const InputDecoration(
            hintText: 'Tempel teks KENCANA_MASTER:{...} dari WhatsApp',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal')),
          ElevatedButton(
            onPressed: () async {
              final ok = await StorageService.importMasterJson(ctrl.text);
              if (mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(ok
                        ? 'Master Blok & BJR, Pemanen, Mandor berhasil di-import!'
                        : 'Format teks tidak valid!'),
                  ),
                );
                if (ok) _load();
              }
            },
            child: const Text('Import'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Master Data & BJR Blok'),
        actions: [
          IconButton(
            tooltip: 'Bagikan Master Data ke WA',
            icon: const Icon(Icons.share),
            onPressed: _exportMasterWa,
          ),
          IconButton(
            tooltip: 'Import Master Data dari WA',
            icon: const Icon(Icons.download_rounded),
            onPressed: _importMasterDialog,
          ),
        ],
        bottom: TabBar(
          controller: _tabCtrl,
          isScrollable: true,
          indicatorColor: const Color(0xFFFACC15),
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(text: 'Blok & BJR'),
            Tab(text: 'Pemanen'),
            Tab(text: 'Mandor'),
            Tab(text: 'Koperasi'),
            Tab(text: 'Pekerjaan'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          // TAB 1: BLOK & BJR
          ListView(
            padding: const EdgeInsets.all(14),
            children: [
              ElevatedButton.icon(
                onPressed: () => _blokDialog(),
                icon: const Icon(Icons.add),
                label: const Text('Tambah Blok & Setting BJR'),
                style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1B5E20),
                    foregroundColor: Colors.white),
              ),
              const SizedBox(height: 12),
              ..._blokList.asMap().entries.map((entry) {
                final b = entry.value;
                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.grid_on_rounded,
                        color: Color(0xFF1B5E20)),
                    title: Text('Blok ${b.kodeBlok}',
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('BJR: ${b.bjr.toStringAsFixed(2)} kg/jjg'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Edit BJR',
                          icon: const Icon(Icons.edit, color: Colors.orange),
                          onPressed: () => _blokDialog(editIndex: entry.key),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () async {
                            _blokList.removeAt(entry.key);
                            await StorageService.saveBlokMasterList(_blokList);
                            setState(() {});
                          },
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),

          // TAB 2: PEMANEN
          _buildSimpleMasterList(
            items: _pemanenList,
            icon: Icons.agriculture_rounded,
            btnLabel: 'Tambah Nama Pemanen',
            onAdd: () => _tambahTextDialog(
                'Tambah Pemanen', 'Contoh: Arnoldus', (val) async {
              _pemanenList.add(val);
              await StorageService.savePemanenList(_pemanenList);
              setState(() {});
            }),
            onDelete: (idx) async {
              _pemanenList.removeAt(idx);
              await StorageService.savePemanenList(_pemanenList);
              setState(() {});
            },
          ),

          // TAB 3: MANDOR
          _buildSimpleMasterList(
            items: _mandorList,
            icon: Icons.person,
            btnLabel: 'Tambah Nama Mandor',
            onAdd: () =>
                _tambahTextDialog('Tambah Mandor', 'Nama Mandor', (val) async {
              _mandorList.add(val);
              await StorageService.saveMandorList(_mandorList);
              setState(() {});
            }),
            onDelete: (idx) async {
              _mandorList.removeAt(idx);
              await StorageService.saveMandorList(_mandorList);
              setState(() {});
            },
          ),

          // TAB 4: KOPERASI
          _buildSimpleMasterList(
            items: _koperasiList,
            icon: Icons.business,
            btnLabel: 'Tambah Koperasi / Afdeling',
            onAdd: () => _tambahTextDialog(
                'Tambah Koperasi / Unit', 'Contoh: KOP. BSP', (val) async {
              _koperasiList.add(val);
              await StorageService.saveKoperasiList(_koperasiList);
              setState(() {});
            }),
            onDelete: (idx) async {
              _koperasiList.removeAt(idx);
              await StorageService.saveKoperasiList(_koperasiList);
              setState(() {});
            },
          ),

          // TAB 5: JENIS PEKERJAAN
          ListView(
            padding: const EdgeInsets.all(14),
            children: [
              ElevatedButton.icon(
                onPressed: _tambahKategoriDialog,
                icon: const Icon(Icons.add),
                label: const Text('Tambah Jenis Pekerjaan Baru'),
                style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1B5E20),
                    foregroundColor: Colors.white),
              ),
              const SizedBox(height: 12),
              ..._kategoriList.asMap().entries.map((entry) {
                final k = entry.value;
                return Card(
                  child: ListTile(
                    title: Text(k.nama,
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(
                        'Format: ${k.template.name} • Satuan: ${k.defaultSatuan}'),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () async {
                        _kategoriList.removeAt(entry.key);
                        await StorageService.saveKategoriList(_kategoriList);
                        setState(() {});
                      },
                    ),
                  ),
                );
              }),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSimpleMasterList({
    required List<String> items,
    required IconData icon,
    required String btnLabel,
    required VoidCallback onAdd,
    required Function(int) onDelete,
  }) {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        ElevatedButton.icon(
          onPressed: onAdd,
          icon: const Icon(Icons.add),
          label: Text(btnLabel),
          style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1B5E20),
              foregroundColor: Colors.white),
        ),
        const SizedBox(height: 12),
        ...items.asMap().entries.map((entry) => Card(
              child: ListTile(
                leading: Icon(icon, color: const Color(0xFF1B5E20)),
                title: Text(entry.value,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                trailing: IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () => onDelete(entry.key),
                ),
              ),
            )),
      ],
    );
  }
}
