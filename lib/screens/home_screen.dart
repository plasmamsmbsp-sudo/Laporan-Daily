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
            'Hapus laporan ${lap.namaAktivitas} tanggal${DateFormat('dd/MM/yyyy').format(lap.tanggal)}?'),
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
  
