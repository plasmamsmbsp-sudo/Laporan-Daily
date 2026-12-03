import 'package:flutter/material.dart';
import '../models/ops_models.dart';
import '../services/storage_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  List<String> _mandorList = [];
  List<String> _koperasiList = [];
  List<KategoriPekerjaanConfig> _kategoriList = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final m = await StorageService.getMandorList();
    final k = await StorageService.getKoperasiList();
    final kat = await StorageService.getKategoriList();
    setState(() {
      _mandorList = m;
      _koperasiList = k;
      _kategoriList = kat;
    });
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
                      labelText: 'Nama Pekerjaan (misal: Tebas Gawangan)'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<JenisTemplate>(
                  value: selectedTemplate,
                  decoration:
                      const InputDecoration(labelText: 'Format Laporan WA'),
                  items: const [
                    DropdownMenuItem(
                        value: JenisTemplate.singleTarget,
                        child: Text('Format Tunggal (Seperti Pemupukan)')),
                    DropdownMenuItem(
                        value: JenisTemplate.multiSubTarget,
                        child: Text('Format Multi-Sub (Seperti Chemis)')),
                    DropdownMenuItem(
                        value: JenisTemplate.panenDual,
                        child: Text('Format Dual Target (Seperti Panen)')),
                  ],
                  onChanged: (v) => setDlg(() => selectedTemplate = v!),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: satuanCtrl,
                  decoration: const InputDecoration(
                      labelText: 'Satuan Default (Ha / kg / pokok / m)'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: subCtrl,
                  decoration: const InputDecoration(
                      labelText: 'Sub-Item Default (pisahkan koma)'),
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
                if (mounted) Navigator.pop(ctx);
                _load();
              },
              child: const Text('Simpan'),
            )
          ],
        ),
      ),
    );
  }

  void _tambahTextDialog(String title, Function(String) onSave) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(title),
        content: TextField(controller: ctrl, autofocus: true),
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
            child: const Text('Tambah'),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan Master & Format')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Daftar Jenis Pekerjaan & Format',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              IconButton(
                icon: const Icon(Icons.add_circle, color: Color(0xFF1B5E20)),
                onPressed: _tambahKategoriDialog,
              )
            ],
          ),
          ..._kategoriList.map((k) => Card(
                child: ListTile(
                  title: Text(k.nama,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(
                      'Format: ${k.template.name} • Satuan: ${k.defaultSatuan}'),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    onPressed: () async {
                      _kategoriList.removeWhere((e) => e.id == k.id);
                      await StorageService.saveKategoriList(_kategoriList);
                      _load();
                    },
                  ),
                ),
              )),
          const Divider(height: 28),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Master Nama Mandor',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              IconButton(
                icon: const Icon(Icons.add_circle, color: Color(0xFF1B5E20)),
                onPressed: () => _tambahTextDialog('Tambah Mandor', (val) async {
                  _mandorList.add(val);
                  await StorageService.saveMandorList(_mandorList);
                  _load();
                }),
              )
            ],
          ),
          Wrap(
            spacing: 8,
            children: _mandorList
                .map((m) => Chip(
                      label: Text(m),
                      onDeleted: () async {
                        _mandorList.remove(m);
                        await StorageService.saveMandorList(_mandorList);
                        _load();
                      },
                    ))
                .toList(),
          ),
          const Divider(height: 28),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Master Unit / Koperasi',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              IconButton(
                icon: const Icon(Icons.add_circle, color: Color(0xFF1B5E20)),
                onPressed: () =>
                    _tambahTextDialog('Tambah Unit/Koperasi', (val) async {
                  _koperasiList.add(val);
                  await StorageService.saveKoperasiList(_koperasiList);
                  _load();
                }),
              )
            ],
          ),
          Wrap(
            spacing: 8,
            children: _koperasiList
                .map((k) => Chip(
                      label: Text(k),
                      onDeleted: () async {
                        _koperasiList.remove(k);
                        await StorageService.saveKoperasiList(_koperasiList);
                        _load();
                      },
                    ))
                .toList(),
          ),
        ],
      ),
    );
  }
}
