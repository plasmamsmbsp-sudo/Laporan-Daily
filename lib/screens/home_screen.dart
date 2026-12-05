import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import '../models/ops_models.dart';
import '../services/cloud_sync_service.dart';
import '../services/excel_service.dart';
import '../services/storage_service.dart';
import '../services/wa_formatter_service.dart';
import '../widgets/poster_generator_sheet.dart';
import '../widgets/sync_laporan_dialog.dart';
import 'input_realisasi_screen.dart';
import 'rapor_panen_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<RealisasiLaporan> _laporanList = [];
  List<KategoriPekerjaanConfig> _kategoriList = [];
  String _filterKategori = 'SEMUA';
  bool _isHost = false;
  bool _isSyncing = false;
  String _userName = 'Tim Lapangan';

  @override
  void initState() {
    super.initState();
    _initAll();
  }

  Future<void> _initAll() async {
    await _loadData();
    await _syncCloud(silent: true);
  }

  Future<void> _loadData() async {
    final laps = await StorageService.getLaporanList();
    final kats = await StorageService.getKategoriList();
    final host = await CloudSyncService.isHostMode();
    final uName = await CloudSyncService.getDeviceUserName();
    if (!mounted) return;
    setState(() {
      _laporanList = laps;
      _kategoriList = kats;
      _isHost = host;
      _userName = uName;
    });
  }

  Future<void> _syncCloud({bool silent = false}) async {
    if (_isSyncing) return;
    setState(() => _isSyncing = true);
    final count = await CloudSyncService.pullAndMergeFromCloud();
    await _loadData();
    if (!mounted) return;
    setState(() => _isSyncing = false);

    if (!silent) {
      final errDetail = CloudSyncService.lastSyncError.isNotEmpty
          ? '\nDetail: ${CloudSyncService.lastSyncError}'
          : '';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 8),
          backgroundColor:
              count >= 0 ? const Color(0xFF15803D) : Colors.orange.shade800,
          content: Text(
            count >= 0
                ? 'Sinkronisasi Real-Time Berhasil ($count data diperbarui)'
                : 'Gagal terhubung ke server.$errDetail',
          ),
        ),
      );
    }
  }
    Future<void> _toggleHostModeDialog() async {
    if (_isHost) {
      final action = await showDialog<String>(
        context: context,
        builder: (ctx) {
          final pinCtrl = TextEditingController();
          return AlertDialog(
            title: const Text('Mode HOST Aktif (Bro Sukri)'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                    'Anda sedang masuk sebagai HOST. Anda dapat mengunci/membuka kunci semua laporan.'),
                const SizedBox(height: 12),
                TextField(
                  controller: pinCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Ubah PIN Host Baru (Opsional)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () async {
                  if (pinCtrl.text.trim().length >= 4) {
                    await CloudSyncService.setHostPin(pinCtrl.text.trim());
                    if (ctx.mounted) Navigator.pop(ctx, 'pin_changed');
                  }
                },
                child: const Text('Simpan PIN Baru'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, 'logout'),
                child: const Text('Keluar Mode Host',
                    style: TextStyle(color: Colors.red)),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Tutup'),
              ),
            ],
          );
        },
      );
      if (action == 'logout') {
        await CloudSyncService.disableHostMode();
        await _loadData();
      } else if (action == 'pin_changed' && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('PIN Host berhasil diperbarui!')),
        );
      }
      return;
    }

    final pinCtrl = TextEditingController();
    final nameCtrl = TextEditingController(text: _userName);
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Identitas & Kunci Host'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('1. Nama Perangkat / Mandor / Kerani:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
            const SizedBox(height: 6),
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(
                hintText: 'Misal: Ebhy / Mas Budi / Meti',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const Divider(height: 24),
            const Text('2. Masuk Mode HOST (Khusus Asisten):',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
            const SizedBox(height: 6),
            TextField(
              controller: pinCtrl,
              obscureText: true,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Masukkan PIN Host (Default: 1234)',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () async {
              if (nameCtrl.text.trim().isNotEmpty) {
                await CloudSyncService.saveDeviceUserName(nameCtrl.text.trim());
              }
              if (ctx.mounted) Navigator.pop(ctx);
              await _loadData();
            },
            child: const Text('Simpan Nama User'),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1B5E20),
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              final ok =
                  await CloudSyncService.verifyAndEnableHost(pinCtrl.text);
              if (ctx.mounted) Navigator.pop(ctx);
              await _loadData();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    backgroundColor: ok ? Colors.green : Colors.red,
                    content: Text(ok
                        ? 'Mode HOST Aktif! Anda dapat mengunci/membuka data.'
                        : 'PIN Host salah!'),
                  ),
                );
              }
            },
            icon: const Icon(Icons.admin_panel_settings, size: 18),
            label: const Text('Aktifkan Host'),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleLockLaporan(RealisasiLaporan lap) async {
    if (!_isHost) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Colors.red,
          content: Text('Hanya HOST yang bisa mengunci atau membuka kunci data!'),
        ),
      );
      return;
    }
    lap.isLockedByHost = !lap.isLockedByHost;
    lap.updatedAtIso = DateTime.now().toIso8601String();
    await StorageService.saveLaporan(lap);
    await CloudSyncService.pushLaporanToCloud(lap);
    await _loadData();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor:
              lap.isLockedByHost ? Colors.amber.shade800 : Colors.green,
          content: Text(lap.isLockedByHost
              ? 'Data DIKUNCI oleh Host (User lain tidak bisa edit)'
              : 'Kunci data DIBUKA oleh Host'),
        ),
      );
    }
  }

  Future<void> _hapusLaporan(RealisasiLaporan lap) async {
    if (lap.isLockedByHost && !_isHost) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Colors.red,
          content: Text('Data sudah dikunci HOST, tidak dapat dihapus!'),
        ),
      );
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Laporan?'),
        content: Text(
            'Hapus laporan ${lap.namaAktivitas} tanggal ${DateFormat('dd/MM/yyyy').format(lap.tanggal)}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (ok == true) {
      await StorageService.deleteLaporan(lap.id);
      await CloudSyncService.deleteLaporanFromCloud(lap.id);
      await _loadData();
    }
  }

  void _kirimTeksWA(RealisasiLaporan lap) {
    final text = WaFormatterService.generateWhatsAppText(lap);
    Share.share(text);
  }

  void _bukaPosterAI(RealisasiLaporan lap) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => PosterGeneratorSheet(laporan: lap),
    );
  }

  Future<void> _lanjutkanLaporan(RealisasiLaporan lap) async {
    if (lap.isLockedByHost && !_isHost) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Colors.red,
          content: Text('Data dikunci HOST. Hubungi Asisten untuk membuka kunci.'),
        ),
      );
      return;
    }
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => InputRealisasiScreen(continueFrom: lap),
      ),
    );
    _loadData();
  }

  Future<void> _bukaRaporPanen() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const RaporPanenScreen()),
    );
    _loadData();
  }
    @override
  Widget build(BuildContext context) {
    final filtered = _filterKategori == 'SEMUA'
        ? _laporanList
        : _laporanList
            .where((e) => e.namaAktivitas == _filterKategori)
            .toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Image.asset(
                'assets/logo_kencana.png',
                width: 28,
                height: 28,
                fit: BoxFit.contain,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('REALISASI HARIAN',
                      style:
                          TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
                  Text(
                    _isHost ? 'MODE: HOST (ASISTEN)' : 'USER: $_userName',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: _isHost
                          ? const Color(0xFFFACC15)
                          : const Color(0xFFDCFCE7),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Rapor Pemanen, Peringkat & Excel',
            icon: const Icon(Icons.emoji_events_rounded,
                color: Color(0xFFFACC15)),
            onPressed: _bukaRaporPanen,
          ),
          IconButton(
            tooltip: 'Sinkronisasi Real-Time Internet',
            icon: _isSyncing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2),
                  )
                : const Icon(Icons.cloud_sync_rounded),
            onPressed: () => _syncCloud(silent: false),
          ),
          IconButton(
            tooltip: 'Mode Host / Kunci Keamanan',
            icon: Icon(
              _isHost ? Icons.verified_user : Icons.lock_person_outlined,
              color: _isHost ? const Color(0xFFFACC15) : Colors.white,
            ),
            onPressed: _toggleHostModeDialog,
          ),
          PopupMenuButton<String>(
            tooltip: 'Menu Lainnya',
            onSelected: (val) async {
              if (val == 'rapor_panen') {
                await _bukaRaporPanen();
              } else if (val == 'excel') {
                if (_laporanList.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('Belum ada data untuk di-export')),
                  );
                  return;
                }
                ExcelService.exportToExcel(_laporanList);
              } else if (val == 'import_json') {
                SyncLaporanDialog.showImportDialog(
                  context,
                  onImported: _loadData,
                );
              } else if (val == 'share_all') {
                SyncLaporanDialog.showShareOptions(
                  context,
                  targetList: _laporanList,
                  title: 'Share Semua Data Realisasi (Offline)',
                );
              } else if (val == 'settings') {
                if (!_isHost) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      backgroundColor: Colors.orange,
                      content: Text(
                          'Aktifkan Mode HOST dulu untuk mengubah Master Data & BJR'),
                    ),
                  );
                  return;
                }
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SettingsScreen()),
                );
                _loadData();
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'rapor_panen',
                child: Row(
                  children: [
                    Icon(Icons.emoji_events_rounded,
                        color: Color(0xFFB45309), size: 20),
                    SizedBox(width: 8),
                    Text('Rapor Pemanen & Excel'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'settings',
                child: Row(
                  children: [
                    Icon(Icons.settings, color: Color(0xFF1B5E20), size: 20),
                    SizedBox(width: 8),
                    Text('Master Data & BJR (Host)'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'excel',
                child: Row(
                  children: [
                    Icon(Icons.table_view_rounded,
                        color: Color(0xFF1B5E20), size: 20),
                    SizedBox(width: 8),
                    Text('Export Rekap Excel'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'import_json',
                child: Row(
                  children: [
                    Icon(Icons.download_for_offline_rounded,
                        color: Color(0xFF1B5E20), size: 20),
                    SizedBox(width: 8),
                    Text('Import Backup JSON'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'share_all',
                child: Row(
                  children: [
                    Icon(Icons.send_to_mobile,
                        color: Color(0xFF1B5E20), size: 20),
                    SizedBox(width: 8),
                    Text('Share Backup JSON'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            color: const Color(0xFF1B5E20),
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _chipFilter('SEMUA'),
                  ..._kategoriList.map((k) => _chipFilter(k.nama)),
                ],
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => _syncCloud(silent: false),
              child: filtered.isEmpty
                  ? ListView(
                      children: [
                        SizedBox(
                            height: MediaQuery.of(context).size.height * 0.25),
                        Icon(Icons.cloud_done_outlined,
                            size: 64, color: Colors.grey.shade400),
                        const SizedBox(height: 12),
                        const Center(
                          child: Text('Belum ada laporan realisasi',
                              style: TextStyle(color: Colors.grey)),
                        ),
                        const SizedBox(height: 6),
                        const Center(
                          child: Text(
                              'Tarik layar ke bawah untuk sinkronisasi real-time',
                              style:
                                  TextStyle(fontSize: 12, color: Colors.grey)),
                        ),
                      ],
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(12, 12, 12, 84),
                      itemCount: filtered.length,
                      itemBuilder: (_, i) => _buildLaporanCard(filtered[i]),
                    ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFF1B5E20),
        foregroundColor: Colors.white,
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const InputRealisasiScreen()),
          );
          _loadData();
        },
        icon: const Icon(Icons.add_circle_outline),
        label: const Text('Input Realisasi',
            style: TextStyle(fontWeight: FontWeight.bold)),
      ),
    );
  }
    Widget _chipFilter(String label) {
    final active = _filterKategori == label;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: active,
        onSelected: (_) => setState(() => _filterKategori = label),
        selectedColor: const Color(0xFFFACC15),
        backgroundColor: const Color(0xFF14532D),
        labelStyle: TextStyle(
          color: active ? const Color(0xFF14532D) : Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _buildLaporanCard(RealisasiLaporan lap) {
    final tglStr = DateFormat('dd MMM yyyy', 'id_ID').format(lap.tanggal);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 1.5,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: lap.isLockedByHost
              ? Colors.amber.shade600
              : Colors.grey.shade200,
          width: lap.isLockedByHost ? 1.5 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    lap.namaAktivitas,
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                      color: Color(0xFF1B5E20),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '$tglStr • ${lap.koperasi} • Mandor: ${lap.mandor}',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
            ),
            const Divider(height: 16),
            _buildCardRingkasan(lap),
            const Divider(height: 16),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                OutlinedButton.icon(
                  onPressed: () => _lanjutkanLaporan(lap),
                  icon: const Icon(Icons.edit_note, size: 16),
                  label: const Text('Edit / Lanjut',
                      style: TextStyle(fontSize: 12)),
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF15803D),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => _kirimTeksWA(lap),
                  icon: const Icon(Icons.share, size: 16),
                  label: const Text('Kirim WA', style: TextStyle(fontSize: 12)),
                ),
                OutlinedButton.icon(
                  onPressed: () => _bukaPosterAI(lap),
                  icon: const Icon(Icons.image_outlined, size: 16),
                  label: const Text('Poster', style: TextStyle(fontSize: 12)),
                ),
                IconButton(
                  tooltip: lap.isLockedByHost ? 'Buka Kunci' : 'Kunci Laporan',
                  icon: Icon(
                    lap.isLockedByHost ? Icons.lock : Icons.lock_open,
                    size: 20,
                    color:
                        lap.isLockedByHost ? Colors.amber.shade800 : Colors.grey,
                  ),
                  onPressed: () => _toggleLockLaporan(lap),
                ),
                IconButton(
                  tooltip: 'Hapus Laporan',
                  icon: const Icon(Icons.delete_outline,
                      size: 20, color: Colors.red),
                  onPressed: () => _hapusLaporan(lap),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCardRingkasan(RealisasiLaporan lap) {
    if (lap.jenisTemplate == JenisTemplate.lhpPanen) {
      final totalJjg =
          lap.blokLhpList.fold<int>(0, (s, b) => s + b.totalJjg);
      final totalBrndl =
          lap.blokLhpList.fold<double>(0, (s, b) => s + b.totalBrndl);
      final totalHk =
          lap.blokLhpList.fold<int>(0, (s, b) => s + b.totalHk);
      final totalHa =
          lap.blokLhpList.fold<double>(0, (s, b) => s + b.totalHa);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '• Total Panen: $totalJjg Jjg | Ha: ${WaFormatterService.fmtNum(totalHa)} | HK: $totalHk | Brdl: ${WaFormatterService.fmtNum(totalBrndl)} kg (${lap.blokLhpList.length} Blok)',
            style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1B5E20)),
          ),
          if (lap.blokLhpList.isNotEmpty) ...[
            const SizedBox(height: 8),
            ...lap.blokLhpList.map((b) {
              return Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0FDF4),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFBBF7D0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Blok ${b.kodeBlok}${b.isScoutHarvesting ? " (Scout)" : ""} • ${b.totalJjg} Jjg | ${WaFormatterService.fmtNum(b.totalHa)} Ha | Brdl ${WaFormatterService.fmtNum(b.totalBrndl)} kg',
                      style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF14532D)),
                    ),
                    const SizedBox(height: 3),
                    ...b.pemanenList.map((p) => Padding(
                          padding: const EdgeInsets.only(left: 6, top: 2),
                          child: Text(
                            '- ${p.nama}: ${p.jjg} Jjg | ${WaFormatterService.fmtNum(p.ha)} Ha | Brdl ${WaFormatterService.fmtNum(p.brndl)} kg',
                            style: const TextStyle(
                                fontSize: 11.5, color: Colors.black87),
                          ),
                        )),
                  ],
                ),
              );
            }),
          ],
        ],
      );
    }

    if (lap.jenisTemplate == JenisTemplate.restanPanen ||
        lap.jenisTemplate == JenisTemplate.lhpRestanGabungan) {
      final r = lap.restanData ?? RestanData();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '• Panen HI: ${r.panenHiJjg} Jjg (${WaFormatterService.fmtNum(r.panenHiKg)} kg) | Kirim: ${r.totalKirimJjg} Jjg (${WaFormatterService.fmtNum(r.totalKirimKg)} kg)',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 3),
          Text(
            '• Restan Blok: ${r.totalBlokRestanJjg} Jjg (${WaFormatterService.fmtNum(r.totalBlokRestanKg)} kg) | Terminal: ${r.totalTerminalJjg} Jjg (${WaFormatterService.fmtNum(r.totalTerminalKg)} kg)',
            style: const TextStyle(fontSize: 12, color: Colors.black87),
          ),
          const SizedBox(height: 3),
          Text(
            '• TOTAL RESTAN HI: ${r.restanHiJjg} Jjg (${WaFormatterService.fmtNum(r.restanHiKg)} kg)',
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1B5E20)),
          ),
        ],
      );
    }

    return Column(
      children: lap.items
          .map((sub) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        '• ${sub.subJudul}: HI ${WaFormatterService.fmtNum(sub.actualHi)} | SHI ${WaFormatterService.fmtNum(sub.actualShi)}',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ))
          .toList(),
    );
  }
}
