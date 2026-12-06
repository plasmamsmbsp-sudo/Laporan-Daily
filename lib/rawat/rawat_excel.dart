import 'dart:io';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'rawat_models.dart';

class RawatExcel {
  static String _esc(String v) => '"${v.replaceAll('"', '""')}"';

  static Future<File> generateExcel({
    required String kopAfdeling,
    required List<LogPekerjaanRawat> logs,
    required List<BlokTargetRawat> blokTargets,
  }) async {
    final tglNow = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final sb = StringBuffer();

    sb.writeln(_esc(kopAfdeling));
    sb.writeln(_esc('REKAPITULASI REALISASI RAWAT ($tglNow)'));
    sb.writeln('');

    // 1. Rekapan per Blok
    sb.writeln('=== REKAPAN PER BLOK ===');
    sb.writeln('Blok,Pekerjaan,Real HI (Ha),Real SHI (Ha),Pupuk (Kg),Tebas Sisa (Ha),Pruning Sisa (Pkk)');
    for (final l in logs) {
      BlokTargetRawat? bt;
      for (final b in blokTargets) {
        if (b.blok.toUpperCase() == l.blok.toUpperCase()) {
          bt = b;
          break;
        }
      }
      final sisaTebas = bt == null
          ? 0.0
          : (bt.targetTebasHa - (bt.realHiTebasHa + l.tebasHariIniHa)).clamp(0.0, 999999.0);
      final sisaPrun = bt == null
          ? 0
          : (bt.targetPruningPokok - (bt.realHiPruningPokok + l.pruningHariIniPokok)).clamp(0, 99999999);

      sb.writeln([
        _esc(l.blok),
        _esc(l.jenisPekerjaan),
        _esc(l.realHiHa.toStringAsFixed(2)),
        _esc(l.realShiHa(l.realHiHa).toStringAsFixed(2)),
        _esc(l.realisasiPupukKg.toStringAsFixed(1)),
        _esc(sisaTebas.toStringAsFixed(2)),
        _esc('$sisaPrun'),
      ].join(','));
    }

    sb.writeln('');

    // 2. Rekapan Mingguan
    sb.writeln('=== REKAPAN MINGGUAN ===');
    sb.writeln('Periode Minggu,Jumlah Entri,Total Real HI (Ha),Total Pupuk (Kg),Total Tebas (Ha)');
    final Map<String, List<LogPekerjaanRawat>> perMinggu = {};
    for (final l in logs) {
      final dt = DateTime.tryParse(l.tanggal) ?? DateTime.now();
      final mingguKe = 'Minggu ${((dt.day - 1) ~/ 7) + 1} (${dt.month}/${dt.year})';
      perMinggu.putIfAbsent(mingguKe, () => []).add(l);
    }
    perMinggu.forEach((periode, list) {
      sb.writeln([
        _esc(periode),
        _esc('${list.length}'),
        _esc(list.fold(0.0, (s, x) => s + x.realHiHa).toStringAsFixed(2)),
        _esc(list.fold(0.0, (s, x) => s + x.realisasiPupukKg).toStringAsFixed(1)),
        _esc(list.fold(0.0, (s, x) => s + x.tebasHariIniHa).toStringAsFixed(2)),
      ].join(','));
    });

    sb.writeln('');

    // 3. Rekapan Bulanan
    sb.writeln('=== REKAPAN BULANAN ===');
    sb.writeln('Bulan,Jumlah Entri,Total Real HI (Ha),Total Pupuk (Kg),Total Pruning (Pkk)');
    final Map<String, List<LogPekerjaanRawat>> perBulan = {};
    for (final l in logs) {
      final dt = DateTime.tryParse(l.tanggal) ?? DateTime.now();
      final blnKey = DateFormat('MMMM yyyy').format(dt);
      perBulan.putIfAbsent(blnKey, () => []).add(l);
    }
    perBulan.forEach((bln, list) {
      sb.writeln([
        _esc(bln),
        _esc('${list.length}'),
        _esc(list.fold(0.0, (s, x) => s + x.realHiHa).toStringAsFixed(2)),
        _esc(list.fold(0.0, (s, x) => s + x.realisasiPupukKg).toStringAsFixed(1)),
        _esc('${list.fold(0, (s, x) => s + x.pruningHariIniPokok)}'),
      ].join(','));
    });

    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/Rekap_Rawat_$tglNow.csv');
    await file.writeAsString(sb.toString(), flush: true);
    return file;
  }
}
