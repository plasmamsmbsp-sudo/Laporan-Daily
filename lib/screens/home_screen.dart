import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import '../models/ops_models.dart';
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

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final laps = await StorageService.getLaporanList();
    final kats = await StorageService.getKategoriList();
    setState(() {
      _laporanList = laps;
      _kategoriList = kats;
    });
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
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => InputRealisasiScreen(continueFrom: lap),
      ),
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
                width: 30,
                height: 30,
                fit: BoxFit.contain,
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('REALISASI HARIAN',
                      style:
                          TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                  Text('PT Kencana Agri • Plasma Wanggarasi',
                      style:
                          TextStyle(fontSize: 10, color: Color(0xFFFEF08A))),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Import Data dari HP Lain',
            icon: const Icon(Icons.download_for_offline_rounded),
            onPressed: () {
              SyncLaporanDialog.showImportDialog(
                context,
                onImported: _loadData,
              );
            },
          ),
          IconButton(
            tooltip: 'Export Rekap Excel',
            icon: const Icon(Icons.table_view_rounded),
            onPressed: () {
              if (_laporanList.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('Belum ada data untuk di-export')),
                );
                return;
              }
              ExcelService.exportToExcel(_laporanList);
            },
          ),
          PopupMenuButton<String>(
            tooltip: 'Menu Lainnya',
            onSelected: (val) async {
              if (val == 'share_all') {
                SyncLaporanDialog.showShareOptions(
                  context,
                  targetList: _laporanList,
                  title: 'Share Semua Data Realisasi ke HP Lain',
                );
              } else if (val == 'settings') {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SettingsScreen()),
                );
                _loadData();
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'settings',
                child: Row(
                  children: [
                    Icon(Icons.settings, color: Color(0xFF1B5E20), size: 20),
                    SizedBox(width: 8),
                    Text('Master Data & BJR Blok'),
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
                    Text('Share Semua Data ke HP Lain'),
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
            child: filtered.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.assignment_outlined,
                            size: 64, color: Colors.grey.shade400),
                        const SizedBox(height: 12),
                        const Text('Belum ada laporan realisasi hari ini',
                            style: TextStyle(color: Colors.grey)),
                        const SizedBox(height: 8),
                        const Text(
                            'Tekan + Input Realisasi atau ikon Import di atas',
                            style: TextStyle(fontSize: 12, color: Colors.grey)),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: filtered.length,
                    itemBuilder: (_, i) => _buildLaporanCard(filtered[i]),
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
            '• Panen: $totalJjg Jjg | Ha: ${WaFormatterService.fmtNum(totalHa)} | HK: $totalHk',
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
          Text(
            '• Brondolan: ${WaFormatterService.fmtNum(totalBrndl)} kg (${lap.blokLhpList.length} Blok)',
            style: const TextStyle(fontSize: 12, color: Colors.black87),
          ),
        ],
      );
    }

    if (lap.jenisTemplate == JenisTemplate.restanPanen) {
      final r = lap.restanData ?? RestanData();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '• Restan HI: ${r.restanHiJjg} Jjg (${WaFormatterService.fmtNum(r.restanHiKg)} kg)',
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1B5E20)),
          ),
          Text(
            '• Panen HI: ${r.panenHiJjg} Jjg | Kirim HI: ${r.totalKirimJjg} Jjg | Terminal: ${r.totalTerminalJjg} Jjg',
            style: const TextStyle(fontSize: 12, color: Colors.black87),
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
                        '• ${sub.subJudul}: HI ${WaFormatterService.fmtNum(sub.actualHi)} | SHI ${WaFormatterService.fmtNum(sub.actualShi)} ${sub.satuan}',
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                    Text(
                      'Ach ${WaFormatterService.fmtNum(sub.achievement, maxDec: 1)}%',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1B5E20),
                          fontSize: 13),
                    ),
                  ],
                ),
              ))
          .toList(),
    );
  }

  Widget _buildLaporanCard(RealisasiLaporan lap) {
    final tgl = DateFormat('dd/MM/yyyy').format(lap.tanggal);
    final isLhpOrRestan = lap.jenisTemplate == JenisTemplate.lhpPanen ||
        lap.jenisTemplate == JenisTemplate.restanPanen;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '${lap.koperasi} • ${lap.namaAktivitas}',
                    style: const TextStyle(
                      color: Color(0xFF166534),
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
                Row(
                  children: [
                    Text(tgl,
                        style: const TextStyle(
                            fontSize: 12, color: Colors.black54)),
                    PopupMenuButton<String>(
                      onSelected: (val) async {
                        if (val == 'share_device') {
                          SyncLaporanDialog.showShareOptions(
                            context,
                            targetList: [lap],
                            title: 'Kirim Laporan Ini ke HP Lain',
                          );
                        } else if (val == 'continue') {
                          await _lanjutkanLaporan(lap);
                        } else if (val == 'copy') {
                          final txt =
                              WaFormatterService.generateWhatsAppText(lap);
                          await Clipboard.setData(ClipboardData(text: txt));
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text('Teks laporan WA disalin!')),
                            );
                          }
                        } else if (val == 'edit') {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  InputRealisasiScreen(existing: lap),
                            ),
                          );
                          _loadData();
                        } else if (val == 'delete') {
                          await StorageService.deleteLaporan(lap.id);
                          _loadData();
                        }
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                            value: 'share_device',
                            child: Text('Kirim Data ke HP Lain (File / WA)',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF15803D)))),
                        PopupMenuItem(
                            value: 'continue',
                            child: Text('Lanjutkan Hari Berikutnya')),
                        PopupMenuItem(
                            value: 'copy', child: Text('Salin Teks WA')),
                        PopupMenuItem(value: 'edit', child: Text('Edit Data')),
                        PopupMenuItem(
                            value: 'delete',
                            child: Text('Hapus',
                                style: TextStyle(color: Colors.red))),
                      ],
                    )
                  ],
                ),
              ],
            ),
            if (!isLhpOrRestan) ...[
              const SizedBox(height: 6),
              Text('Mandor: ${lap.mandor}',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 15)),
            ],
            const Divider(height: 16),
            _buildCardRingkasan(lap),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _lanjutkanLaporan(lap),
                icon: const Icon(Icons.fast_forward_rounded, size: 18),
                label: Text(
                  isLhpOrRestan
                      ? 'Buat Laporan Hari Berikutnya'
                      : 'Lanjutkan Realisasi (Auto SHI)',
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.bold),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF1B5E20),
                  side: const BorderSide(color: Color(0xFF1B5E20)),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _kirimTeksWA(lap),
                    icon: const Icon(Icons.send, size: 16),
                    label: const Text('Kirim Teks WA',
                        style: TextStyle(fontSize: 12)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF15803D),
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _bukaPosterAI(lap),
                    icon: const Icon(Icons.auto_awesome, size: 16),
                    label: const Text('Ubah ke Gambar AI',
                        style: TextStyle(fontSize: 12)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFEAB308),
                      foregroundColor: const Color(0xFF14532D),
                    ),
                  ),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }
}
