import 'package:flutter/material.dart';
import 'addon_models.dart';
import 'addon_storage.dart';

class AddonAbsensiScreen extends StatefulWidget {
  const AddonAbsensiScreen({super.key});

  @override
  State<AddonAbsensiScreen> createState() => _AddonAbsensiScreenState();
}

class _AddonAbsensiScreenState extends State<AddonAbsensiScreen> {
  List<AddonKemandoran> _kemList = [];
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final data = await AddonStorage.loadKemandoran();
    if (!mounted) return;
    setState(() {
      _kemList = data;
      if (_selectedIndex >= _kemList.length) _selectedIndex = 0;
    });
  }

  Future<void> _simpan() async {
    await AddonStorage.saveKemandoran(_kemList);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Master absensi kemandoran tersimpan.')),
      );
    }
  }

  void _tambahKemandoran() {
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
              if (namaCtrl.text.trim().isEmpty) return;
              setState(() {
                _kemList.add(AddonKemandoran(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  nama: namaCtrl.text.trim(),
                  afdeling: afdCtrl.text.trim(),
                ));
                _selectedIndex = _kemList.length - 1;
              });
              _simpan();
              Navigator.pop(context);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  void _tambahKategori() {
    final katCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Tambah Kategori Absensi'),
        content: TextField(
          controller: katCtrl,
          decoration: const InputDecoration(labelText: 'Kategori Baru (misal: Dinas, Lembur)'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () {
              final k = katCtrl.text.trim();
              if (k.isNotEmpty && !_kemList[_selectedIndex].kategoriList.contains(k)) {
                setState(() => _kemList[_selectedIndex].kategoriList.add(k));
                _simpan();
                Navigator.pop(context);
              }
            },
            child: const Text('Tambah'),
          ),
        ],
      ),
    );
  }

  void _formAnggota({AddonKaryawan? existing, int? index}) {
    final kem = _kemList[_selectedIndex];
    final namaCtrl = TextEditingController(text: existing?.nama ?? '');
    final jabCtrl = TextEditingController(text: existing?.jabatan ?? 'Karyawan Rawat');
    final ketCtrl = TextEditingController(text: existing?.keterangan ?? '');
    String kategori = existing?.kategori ?? kem.kategoriList.first;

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
                  value: kem.kategoriList.contains(kategori) ? kategori : kem.kategoriList.first,
                  decoration: const InputDecoration(labelText: 'Kategori Absensi'),
                  items: kem.kategoriList.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                  onChanged: (v) {
                    if (v != null) setLocal(() => kategori = v);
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
                final item = AddonKaryawan(
                  id: existing?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
                  nama: namaCtrl.text.trim(),
                  jabatan: jabCtrl.text.trim(),
                  kategori: kategori,
                  keterangan: ketCtrl.text.trim(),
                );
                setState(() {
                  if (index != null) {
                    kem.anggota[index] = item;
                  } else {
                    kem.anggota.add(item);
                  }
                });
                _simpan();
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
    if (_kemList.isEmpty) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final kem = _kemList[_selectedIndex];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Master Absensi Kemandoran'),
        actions: [
          IconButton(icon: const Icon(Icons.group_add), tooltip: 'Tambah Kemandoran', onPressed: _tambahKemandoran),
          IconButton(icon: const Icon(Icons.category), tooltip: 'Tambah Kategori', onPressed: _tambahKategori),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _formAnggota(),
        icon: const Icon(Icons.add),
        label: const Text('Tambah'),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 50,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              itemCount: _kemList.length,
              itemBuilder: (_, i) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text('${_kemList[i].nama} (${_kemList[i].anggota.length})'),
                  selected: i == _selectedIndex,
                  onSelected: (_) => setState(() => _selectedIndex = i),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Row(
              children: [
                Expanded(
                  child: Text('Kategori: ${kem.kategoriList.join(" • ")}',
                      style: const TextStyle(fontSize: 12, color: Colors.black54)),
                ),
                TextButton.icon(
                  onPressed: _tambahKategori,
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
                          onPressed: () => _formAnggota(existing: a, index: i),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () {
                            setState(() => kem.anggota.removeAt(i));
                            _simpan();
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
