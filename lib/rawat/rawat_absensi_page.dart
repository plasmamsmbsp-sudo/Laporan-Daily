import 'package:flutter/material.dart';
import 'rawat_models.dart';
import 'rawat_storage.dart';

class RawatAbsensiPage extends StatefulWidget {
  const RawatAbsensiPage({super.key});

  @override
  State<RawatAbsensiPage> createState() => _RawatAbsensiPageState();
}

class _RawatAbsensiPageState extends State<RawatAbsensiPage> {
  List<KemandoranAbsensi> _list = [];
  int _selectedIdx = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final data = await RawatStorage.loadKemandoran();
    setState(() {
      _list = data;
      if (_selectedIdx >= _list.length) _selectedIdx = 0;
    });
  }

  Future<void> _save() async {
    await RawatStorage.saveKemandoran(_list);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Master absensi kemandoran tersimpan offline.')),
      );
    }
  }

  void _dialogTambahKemandoran() {
    final namaCtrl = TextEditingController();
    final afdCtrl = TextEditingController(text: 'Afdeling Plasma BSP');
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Tambah Kemandoran'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: namaCtrl, decoration: const InputDecoration(labelText: 'Nama Kemandoran')),
            TextField(controller: afdCtrl, decoration: const InputDecoration(labelText: 'Afdeling')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () {
              if (namaCtrl.text.trim().isNotEmpty) {
                setState(() {
                  _list.add(KemandoranAbsensi(
                    id: DateTime.now().millisecondsSinceEpoch.toString(),
                    namaKemandoran: namaCtrl.text.trim(),
                    afdeling: afdCtrl.text.trim(),
                  ));
                  _selectedIdx = _list.length - 1;
                });
                _save();
                Navigator.pop(context);
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  void _dialogTambahKategori() {
    final katCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Tambah Kategori Absensi'),
        content: TextField(
          controller: katCtrl,
          decoration: const InputDecoration(labelText: 'Nama Kategori (misal: Dinas Luar, Lembur)'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () {
              final k = katCtrl.text.trim();
              if (k.isNotEmpty && !_list[_selectedIdx].kategoriAbsensi.contains(k)) {
                setState(() => _list[_selectedIdx].kategoriAbsensi.add(k));
                _save();
                Navigator.pop(context);
              }
            },
            child: const Text('Tambah'),
          ),
        ],
      ),
    );
  }

  void _dialogKaryawan({AbsensiKaryawan? existing, int? index}) {
    final kem = _list[_selectedIdx];
    final namaCtrl = TextEditingController(text: existing?.nama ?? '');
    final jabCtrl = TextEditingController(text: existing?.jabatan ?? 'Karyawan Rawat');
    final ketCtrl = TextEditingController(text: existing?.keterangan ?? '');
    String kat = existing?.kategori ?? kem.kategoriAbsensi.first;

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(existing == null ? 'Tambah Anggota Absensi' : 'Edit Absensi'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: namaCtrl, decoration: const InputDecoration(labelText: 'Nama')),
                TextField(controller: jabCtrl, decoration: const InputDecoration(labelText: 'Jabatan')),
                DropdownButtonFormField<String>(
                  value: kem.kategoriAbsensi.contains(kat) ? kat : kem.kategoriAbsensi.first,
                  decoration: const InputDecoration(labelText: 'Kategori Absensi'),
                  items: kem.kategoriAbsensi.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                  onChanged: (v) {
                    if (v != null) setLocal(() => kat = v);
                  },
                ),
                TextField(controller: ketCtrl, decoration: const InputDecoration(labelText: 'Keterangan')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
            ElevatedButton(
              onPressed: () {
                if (namaCtrl.text.trim().isEmpty) return;
                final item = AbsensiKaryawan(
                  id: existing?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
                  nama: namaCtrl.text.trim(),
                  jabatan: jabCtrl.text.trim(),
                  kategori: kat,
                  keterangan: ketCtrl.text.trim(),
                );
                setState(() {
                  if (index != null) {
                    kem.anggota[index] = item;
                  } else {
                    kem.anggota.add(item);
                  }
                });
                _save();
                Navigator.pop(context);
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_list.isEmpty) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final kem = _list[_selectedIdx];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Master Absensi Kemandoran'),
        actions: [
          IconButton(icon: const Icon(Icons.group_add), tooltip: 'Tambah Kemandoran', onPressed: _dialogTambahKemandoran),
          IconButton(icon: const Icon(Icons.category), tooltip: 'Tambah Kategori', onPressed: _dialogTambahKategori),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _dialogKaryawan(),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Anggota'),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 52,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              itemCount: _list.length,
              itemBuilder: (_, i) {
                final active = i == _selectedIdx;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text('${_list[i].namaKemandoran} (${_list[i].anggota.length})'),
                    selected: active,
                    onSelected: (_) => setState(() => _selectedIdx = i),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                Expanded(
                  child: Text('Kategori: ${kem.kategoriAbsensi.join(" • ")}',
                      style: const TextStyle(fontSize: 12, color: Colors.black54)),
                ),
                TextButton.icon(
                  onPressed: _dialogTambahKategori,
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('Kategori'),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: kem.anggota.length,
              itemBuilder: (_, i) {
                final a = kem.anggota[i];
                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  child: ListTile(
                    title: Text('${a.nama}  [${a.kategori}]', style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('${a.jabatan}${a.keterangan.isNotEmpty ? " • ${a.keterangan}" : ""}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit, color: Colors.blue),
                          onPressed: () => _dialogKaryawan(existing: a, index: i),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () {
                            setState(() => kem.anggota.removeAt(i));
                            _save();
                          },
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
