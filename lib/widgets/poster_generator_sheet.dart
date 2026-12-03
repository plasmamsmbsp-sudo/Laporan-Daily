import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/ops_models.dart';
import '../services/wa_formatter_service.dart';

class PosterGeneratorSheet extends StatefulWidget {
  final RealisasiLaporan laporan;
  const PosterGeneratorSheet({super.key, required this.laporan});

  @override
  State<PosterGeneratorSheet> createState() => _PosterGeneratorSheetState();
}

class _PosterGeneratorSheetState extends State<PosterGeneratorSheet> {
  final GlobalKey _posterKey = GlobalKey();
  int _selectedTheme = 0;
  bool _isProcessing = false;

  Future<Uint8List?> _capturePoster() async {
    try {
      RenderRepaintBoundary boundary = _posterKey.currentContext!
          .findRenderObject() as RenderRepaintBoundary;
      ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      ByteData? byteData =
          await image.toByteData(format: ui.ImageByteFormat.png);
      return byteData?.buffer.asUint8List();
    } catch (e) {
      return null;
    }
  }

  Future<void> _downloadPoster() async {
    setState(() => _isProcessing = true);
    final bytes = await _capturePoster();
    if (bytes != null) {
      final dir = await getApplicationDocumentsDirectory();
      final fileName =
          'Poster_${widget.laporan.namaAktivitas.replaceAll(' ', '_')}_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.png';
      final file = File('${dir.path}/$fileName');
      await file.writeAsBytes(bytes);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Poster HD siap: $fileName'),
            backgroundColor: const Color(0xFF1B5E20),
          ),
        );
      }
      await Share.shareXFiles(
        [XFile(file.path)],
        subject: fileName,
      );
    }
    setState(() => _isProcessing = false);
  }

  Future<void> _shareToWhatsApp() async {
    setState(() => _isProcessing = true);
    final bytes = await _capturePoster();
    if (bytes != null) {
      final dir = await getTemporaryDirectory();
      final path =
          '${dir.path}/Laporan_Visual_${DateTime.now().millisecondsSinceEpoch}.png';
      final file = File(path);
      await file.writeAsBytes(bytes);

      await Share.shareXFiles(
        [XFile(path)],
        text:
            '*LAPORAN REALISASI ${widget.laporan.namaAktivitas.toUpperCase()}*\n${widget.laporan.koperasi} | Mandor: ${widget.laporan.mandor}',
      );
    }
    setState(() => _isProcessing = false);
  }

  @override
  Widget build(BuildContext context) {
    final lap = widget.laporan;
    final tgl = DateFormat('dd MMMM yyyy').format(lap.tanggal);

    final List<List<Color>> themes = [
      [const Color(0xFF0D4715), const Color(0xFF1B5E20), const Color(0xFF2E7D32)],
      [const Color(0xFF7F5A00), const Color(0xFFB28000), const Color(0xFF1B5E20)],
      [const Color(0xFF111827), const Color(0xFF1F2937), const Color(0xFF065F46)],
    ];

    return DraggableScrollableSheet(
      initialChildSize: 0.92,
      minChildSize: 0.6,
      maxChildSize: 0.96,
      expand: false,
      builder: (_, controller) => Container(
        decoration: const BoxDecoration(
          color: Color(0xFFF3F4F6),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.grey.shade400,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'AI Visual Poster Realisasi',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                  Row(
                    children: [
                      _themeDot(0, const Color(0xFF1B5E20), 'Hijau'),
                      const SizedBox(width: 8),
                      _themeDot(1, const Color(0xFFD97706), 'Emas'),
                      const SizedBox(width: 8),
                      _themeDot(2, const Color(0xFF1F2937), 'Dark'),
                    ],
                  )
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                controller: controller,
                padding: const EdgeInsets.all(16),
                child: RepaintBoundary(
                  key: _posterKey,
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: themes[_selectedTheme],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.25),
                          blurRadius: 15,
                          offset: const Offset(0, 8),
                        )
                      ],
                    ),
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // HEADER POSTER DENGAN LOGO KENCANA
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(4),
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
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFACC15),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    lap.koperasi.toUpperCase(),
                                    style: const TextStyle(
                                      color: Color(0xFF14532D),
                                      fontWeight: FontWeight.w900,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              tgl,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'REALISASI ${lap.namaAktivitas.toUpperCase()}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.engineering,
                                color: Color(0xFFFACC15), size: 16),
                            const SizedBox(width: 6),
                            Text(
                              'Mandor: ${lap.mandor}',
                              style: const TextStyle(
                                color: Color(0xFFFEF08A),
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // KARTU DETAIL PER SUB PEKERJAAN
                        ...lap.items.map((item) {
                          final ach = item.achievement.clamp(0, 100).toDouble();
                          final isGood = item.actualShi >= item.targetShi;
                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                  color: Colors.white.withOpacity(0.2)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        item.subJudul.toUpperCase(),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: isGood
                                            ? const Color(0xFF22C55E)
                                            : const Color(0xFFEF4444),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        'ACH ${WaFormatterService.fmtNum(item.achievement, maxDec: 1)}%',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: LinearProgressIndicator(
                                    value: ach / 100,
                                    minHeight: 8,
                                    backgroundColor: Colors.black26,
                                    valueColor: const AlwaysStoppedAnimation(
                                        Color(0xFFFACC15)),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    _metricBox(
                                      'ACTUAL HI',
                                      '${WaFormatterService.fmtNum(item.actualHi)} ${item.satuan}',
                                    ),
                                    _metricBox(
                                      'ACTUAL SHI',
                                      '${WaFormatterService.fmtNum(item.actualShi)} ${item.satuan}',
                                    ),
                                    _metricBox(
                                      'TARGET SHI',
                                      '${WaFormatterService.fmtNum(item.targetShi)} ${item.satuan}',
                                    ),
                                  ],
                                ),
                                const Divider(color: Colors.white24, height: 18),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Target Bln: ${WaFormatterService.fmtNum(item.targetBulan)} ${item.satuan}',
                                      style: const TextStyle(
                                          color: Colors.white70, fontSize: 11),
                                    ),
                                    Text(
                                      'Sisa: ${WaFormatterService.fmtNum(item.sisaTarget)} ${item.satuan} (${WaFormatterService.fmtNum(item.sisaHari)} HK)',
                                      style: const TextStyle(
                                          color: Color(0xFFFACC15),
                                          fontWeight: FontWeight.w600,
                                          fontSize: 11),
                                    ),
                                  ],
                                ),
                                if (item.jjgHi != null && item.jjgHi! > 0) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    'Janjang HI: ${item.jjgHi} jjg | SHI: ${item.jjgShi} jjg | BJR: ${WaFormatterService.fmtNum(item.bjr ?? 0)}',
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w500),
                                  ),
                                ]
                              ],
                            ),
                          );
                        }),

                        const SizedBox(height: 6),
                        const Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'PT KENCANA AGRI • PLASMA WANGGARASI',
                              style: TextStyle(
                                color: Colors.white60,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.8,
                              ),
                            ),
                            Icon(Icons.verified,
                                color: Color(0xFFFACC15), size: 16),
                          ],
                        )
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // TOMBOL DOWNLOAD & KIRIM GRUP WA
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
              decoration: const BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(color: Colors.black12, blurRadius: 8)
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _isProcessing ? null : _downloadPoster,
                      icon: const Icon(Icons.download_rounded),
                      label: const Text('Download Gambar'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF1B5E20),
                        side: const BorderSide(color: Color(0xFF1B5E20)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _isProcessing ? null : _shareToWhatsApp,
                      icon: const Icon(Icons.share),
                      label: const Text('Kirim ke Grup WA'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1B5E20),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _themeDot(int index, Color color, String label) {
    final selected = _selectedTheme == index;
    return GestureDetector(
      onTap: () => setState(() => _selectedTheme = index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: selected ? color : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: selected ? Colors.white : color,
          ),
        ),
      ),
    );
  }

  Widget _metricBox(String label, String val) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(color: Colors.white60, fontSize: 10)),
          const SizedBox(height: 2),
          Text(val,
              style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 13)),
        ],
      ),
    );
  }
}
