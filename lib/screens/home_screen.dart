import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import '../models/ops_models.dart';
import '../services/cloud_sync_service.dart';
import '../services/excel_rapor_service.dart';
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
  List<BlokMasterConfig> _blokMasterList = [];
  String _filterKategori = 'SEMUA';
  bool _isHost = false;
  bool _isSyncing = false;
  bool _isQuickExcel = false;
  String _userName = 'Tim Lapangan';

  String _fmtInt(num v) => NumberFormat('#,##0', 'id_ID').format(v.round());
  String _fmtDec(num v) => NumberFormat('#,##0.##', 'id_ID').format(v);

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
    final bloks = await StorageService.getBlokMasterList();
    final host = await CloudSyncService.isHostMode();
    final uName = await CloudSyncService.getDeviceUserName();
    if (!mounted) return;
    setState(() {
      _laporanList = laps;
      _kategoriList = kats;
      _blokMasterList = bloks;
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
          duration: const Duration(seconds: 6),
          backgroundColor:
              count >= 0 ? const Color(0xFF047857) : Colors.orange.shade800,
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
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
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
              backgroundColor: const Color(0xFF064E3B),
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

  Future<void> _quickExportRaporBulanIni() async {
    if (_isQuickExcel) return;
    final now = DateTime.now();
    final lhpBulanIni = _laporanList
        .where((l) =>
            l.jenisTemplate == JenisTemplate.lhpPanen &&
            l.tanggal.year == now.year &&
            l.tanggal.month == now.month)
        .toList();

    if (lhpBulanIni.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Belum ada data LHP Panen di bulan ini.')),
      );
      return;
    }

    setState(() => _isQuickExcel = true);
    try {
      final agg = ExcelRaporService.aggregateLhp(
        laporanList: lhpBulanIni,
        blokMasterList: _blokMasterList,
      );
      final periodeStr = DateFormat('MMMM yyyy', 'id_ID').format(now);
      final file = await ExcelRaporService.generateExcelFile(
        agg: agg,
        periodeLabel: periodeStr,
        unitLabel: 'SEMUA UNIT',
      );
      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'Rapor Produktivitas Pemanen & Blok ($periodeStr)',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(backgroundColor: Colors.red, content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isQuickExcel = false);
    }
  }
    @override
  Widget build(BuildContext context) {
    final filtered = _filterKategori == 'SEMUA'
        ? _laporanList
        : _laporanList
            .where((e) => e.namaAktivitas == _filterKategori)
            .toList();

    final now = DateTime.now();
    final todayStr = DateFormat('EEEE, dd MMM yyyy', 'id_ID').format(now);

    int panenHiJjg = 0;
    double panenHiKg = 0;
    int kirimHiJjg = 0;
    double kirimHiKg = 0;
    int restanHiJjg = 0;
    double restanHiKg = 0;

    for (final lap in _laporanList) {
      final isToday = lap.tanggal.year == now.year &&
          lap.tanggal.month == now.month &&
          lap.tanggal.day == now.day;
      if (!isToday) continue;

      if (lap.jenisTemplate == JenisTemplate.lhpPanen) {
        for (final b in lap.blokLhpList) {
          final bjr = StorageService.getBjrForBlok(_blokMasterList, b.kodeBlok);
          panenHiJjg += b.totalJjg;
          panenHiKg += b.totalJjg * bjr;
        }
      } else if (lap.jenisTemplate == JenisTemplate.restanPanen ||
          lap.jenisTemplate == JenisTemplate.lhpRestanGabungan) {
        final r = lap.restanData;
        if (r != null) {
          kirimHiJjg += r.totalKirimJjg;
          kirimHiKg += r.totalKirimKg;
          restanHiJjg += r.restanHiJjg;
          restanHiKg += r.restanHiKg;
          if (panenHiJjg == 0) {
            panenHiJjg += r.panenHiJjg;
            panenHiKg += r.panenHiKg;
          }
        }
      }
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: const Color(0xFF064E3B),
        foregroundColor: Colors.white,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(3.5),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.15),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Image.asset(
                'assets/logo_kencana.png',
                width: 28,
                height: 28,
                fit: BoxFit.contain,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('KENCANA OPS DAILY',
                      style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 14.5,
                          letterSpacing: 0.4)),
                  Row(
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: _isHost
                              ? const Color(0xFFFACC15)
                              : const Color(0xFF4ADE80),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          _isHost
                              ? 'HOST • PLASMA AREA 4'
                              : '$_userName • PLASMA AREA 4',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: _isHost
                                ? const Color(0xFFFACC15)
                                : const Color(0xFFA7F3D0),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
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
                    Icon(Icons.settings, color: Color(0xFF064E3B), size: 20),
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
                        color: Color(0xFF064E3B), size: 20),
                    SizedBox(width: 8),
                    Text('Export Rekap Semua'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'import_json',
                child: Row(
                  children: [
                    Icon(Icons.download_for_offline_rounded,
                        color: Color(0xFF064E3B), size: 20),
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
                        color: Color(0xFF064E3B), size: 20),
                    SizedBox(width: 8),
                    Text('Share Backup JSON'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => _syncCloud(silent: false),
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFF064E3B), Color(0xFF047857)],
                  ),
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(24),
                    bottomRight: Radius.circular(24),
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(14, 4, 14, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          todayStr,
                          style: const TextStyle(
                              color: Color(0xFFA7F3D0),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 9, vertical: 3),
                          decoration: BoxDecoration(
                            color: restanHiJjg > 0
                                ? const Color(0xFFFEF3C7)
                                : const Color(0xFFDCFCE7),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            restanHiJjg > 0
                                ? 'RESTAN HI: ${_fmtInt(restanHiJjg)} JJG'
                                : 'RESTAN HI: NIHIL',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              color: restanHiJjg > 0
                                  ? const Color(0xFFB45309)
                                  : const Color(0xFF15803D),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.11),
                        borderRadius: BorderRadius.circular(16),
                        border:
                            Border.all(color: Colors.white.withOpacity(0.18)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _heroKpiItem(
                              'PANEN HI',
                              '${_fmtInt(panenHiJjg)} Jjg',
                              '${_fmtDec(panenHiKg)} kg',
                              const Color(0xFFFACC15),
                            ),
                          ),
                          Container(
                              width: 1,
                              height: 36,
                              color: Colors.white.withOpacity(0.2)),
                          Expanded(
                            child: _heroKpiItem(
                              'KIRIM PKS',
                              '${_fmtInt(kirimHiJjg)} Jjg',
                              '${_fmtDec(kirimHiKg)} kg',
                              Colors.white,
                            ),
                          ),
                          Container(
                              width: 1,
                              height: 36,
                              color: Colors.white.withOpacity(0.2)),
                          Expanded(
                            child: _heroKpiItem(
                              'SISA RESTAN',
                              '${_fmtInt(restanHiJjg)} Jjg',
                              '${_fmtDec(restanHiKg)} kg',
                              restanHiJjg > 0
                                  ? const Color(0xFFFDE047)
                                  : const Color(0xFF86EFAC),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _quickActionTile(
                            icon: Icons.add_circle_rounded,
                            label: 'Input Baru',
                            iconBg: const Color(0xFFFACC15),
                            iconColor: const Color(0xFF064E3B),
                            onTap: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) =>
                                        const InputRealisasiScreen()),
                              );
                              _loadData();
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _quickActionTile(
                            icon: Icons.emoji_events_rounded,
                            label: 'Rapor & Rank',
                            iconBg: const Color(0xFFFEF3C7),
                            iconColor: const Color(0xFFB45309),
                            onTap: _bukaRaporPanen,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _quickActionTile(
                            icon: Icons.table_view_rounded,
                            label:
                                _isQuickExcel ? 'Proses...' : 'Excel Rapor',
                            iconBg: const Color(0xFFDCFCE7),
                            iconColor: const Color(0xFF15803D),
                            onTap: _quickExportRaporBulanIni,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _quickActionTile(
                            icon: _isSyncing
                                ? Icons.hourglass_top_rounded
                                : Icons.cloud_sync_rounded,
                            label: _isSyncing ? 'Sync...' : 'Sync Cloud',
                            iconBg: const Color(0xFFDBEAFE),
                            iconColor: const Color(0xFF1D4ED8),
                            onTap: () => _syncCloud(silent: false),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'RIWAYAT LAPORAN OPERASIONAL',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF334155),
                            letterSpacing: 0.4,
                          ),
                        ),
                        Text(
                          '${filtered.length} Laporan',
                          style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF047857)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _chipFilter('SEMUA'),
                          ..._kategoriList.map((k) => _chipFilter(k.nama)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (filtered.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.cloud_done_outlined,
                        size: 56, color: Colors.grey.shade400),
                    const SizedBox(height: 10),
                    const Text('Belum ada laporan realisasi',
                        style: TextStyle(
                            color: Colors.black54,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    const Text(
                        'Tarik layar ke bawah untuk sinkronisasi real-time',
                        style: TextStyle(fontSize: 12, color: Colors.grey)),
                  ],
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 90),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (_, i) => _buildLaporanCard(filtered[i]),
                    childCount: filtered.length,
                  ),
                ),
              ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFF064E3B),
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
    Widget _heroKpiItem(
      String title, String primaryVal, String subVal, Color accent) {
    return Column(
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Color(0xFFA7F3D0),
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          primaryVal,
          style: TextStyle(
            color: accent,
            fontSize: 13.5,
            fontWeight: FontWeight.w900,
          ),
        ),
        Text(
          subVal,
          style: TextStyle(
            color: Colors.white.withOpacity(0.85),
            fontSize: 10.5,
          ),
        ),
      ],
    );
  }

  Widget _quickActionTile({
    required IconData icon,
    required String label,
    required Color iconBg,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: iconBg,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 18, color: iconColor),
            ),
            const SizedBox(height: 5),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0F172A),
              ),
            ),
          ],
        ),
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
        selectedColor: const Color(0xFF064E3B),
        backgroundColor: Colors.white,
        side: BorderSide(
          color: active ? const Color(0xFF064E3B) : const Color(0xFFCBD5E1),
        ),
        labelStyle: TextStyle(
          color: active ? Colors.white : const Color(0xFF334155),
          fontWeight: FontWeight.bold,
          fontSize: 11.5,
        ),
      ),
    );
  }

  Widget _buildLaporanCard(RealisasiLaporan lap) {
    final tglStr = DateFormat('dd MMM yyyy', 'id_ID').format(lap.tanggal);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 1.5,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: lap.isLockedByHost
              ? Colors.amber.shade600
              : const Color(0xFFE2E8F0),
          width: lap.isLockedByHost ? 1.6 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFECFDF5),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    lap.namaAktivitas.toUpperCase(),
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 12,
                      color: Color(0xFF064E3B),
                    ),
                  ),
                ),
                const Spacer(),
                if (lap.isLockedByHost)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.lock, size: 12, color: Color(0xFFB45309)),
                        SizedBox(width: 3),
                        Text('TERKUNCI',
                            style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFFB45309))),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.calendar_today_rounded,
                    size: 13, color: Color(0xFF64748B)),
                const SizedBox(width: 4),
                Text(
                  '$tglStr  •  ${lap.koperasi}  •  Mandor: ${lap.mandor}',
                  style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF475569)),
                ),
              ],
            ),
            const Divider(height: 18),
            _buildCardRingkasan(lap),
            const Divider(height: 18),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF064E3B),
                    side: const BorderSide(color: Color(0xFF064E3B)),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () => _lanjutkanLaporan(lap),
                  icon: const Icon(Icons.edit_note, size: 16),
                  label: const Text('Edit / Lanjut',
                      style:
                          TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF059669),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () => _kirimTeksWA(lap),
                  icon: const Icon(Icons.share, size: 16),
                  label: const Text('Kirim WA',
                      style:
                          TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                ),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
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
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: const Color(0xFF064E3B),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Total: ${_fmtInt(totalJjg)} Jjg  |  ${_fmtDec(totalHa)} Ha',
                  style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.white),
                ),
                Text(
                  'Brdl: ${_fmtDec(totalBrndl)} kg • $totalHk HK',
                  style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFFACC15)),
                ),
              ],
            ),
          ),
          if (lap.blokLhpList.isNotEmpty) ...[
            const SizedBox(height: 8),
            ...lap.blokLhpList.map((b) {
              return Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Blok ${b.kodeBlok}${b.isScoutHarvesting ? " (Scout)" : ""} • ${_fmtInt(b.totalJjg)} Jjg | ${_fmtDec(b.totalHa)} Ha | Brdl ${_fmtDec(b.totalBrndl)} kg',
                      style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF064E3B)),
                    ),
                    const SizedBox(height: 3),
                    ...b.pemanenList.map((p) => Padding(
                          padding: const EdgeInsets.only(left: 6, top: 2),
                          child: Text(
                            '- ${p.nama}: ${_fmtInt(p.jjg)} Jjg | ${_fmtDec(p.ha)} Ha | Brdl ${_fmtDec(p.brndl)} kg',
                            style: const TextStyle(
                                fontSize: 11.5, color: Color(0xFF334155)),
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
            '• Panen HI: ${_fmtInt(r.panenHiJjg)} Jjg (${_fmtDec(r.panenHiKg)} kg) | Kirim: ${_fmtInt(r.totalKirimJjg)} Jjg (${_fmtDec(r.totalKirimKg)} kg)',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(
            '• Restan Blok: ${_fmtInt(r.totalBlokRestanJjg)} Jjg (${_fmtDec(r.totalBlokRestanKg)} kg) | Terminal: ${_fmtInt(r.totalTerminalJjg)} Jjg (${_fmtDec(r.totalTerminalKg)} kg)',
            style: const TextStyle(fontSize: 12, color: Color(0xFF475569)),
          ),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFECFDF5),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFA7F3D0)),
            ),
            child: Text(
              'TOTAL RESTAN HI: ${_fmtInt(r.restanHiJjg)} Jjg (${_fmtDec(r.restanHiKg)} kg)',
              style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF064E3B)),
            ),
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
                        '• ${sub.subJudul}: HI ${_fmtDec(sub.actualHi)} | SHI ${_fmtDec(sub.actualShi)}',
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
