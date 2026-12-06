import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:syncfusion_flutter_xlsio/xlsio.dart' as xlsio;
import 'rawat_models.dart';

class RawatExcel {
  static Future<File> generateExcel({
    required String kopAfdeling,
    required List<LogPekerjaanRawat> logs,
    required List<BlokTargetRawat> blokTargets,
  }) async {
    final wb = xlsio.Workbook();
    Uint8List? logoBytes;
    try {
      final data = await rootBundle.load('assets/images/logo_kencana.png');
      logoBytes = data.buffer.asUint8List();
    } catch (_) {}

    final tglNow = DateFormat('yyyy-MM-dd').format(DateTime.now());

    // Sheet 1: Rekapan per Blok
    final sBlok = wb.worksheets[0];
    sBlok.name = 'REKAP_PER_BLOK';
    _kop(sBlok, logoBytes, kopAfdeling, 'REKAPAN RAWAT PER BLOK ($tglNow)', 7);
    final hBlok = ['Blok', 'Pekerjaan', 'Real HI (Ha)', 'Real SHI (Ha)', 'Pupuk (Kg)', 'Tebas Sisa (Ha)', 'Pruning Sisa (Pkk)'];
    for (int i = 0; i < hBlok.length; i++) {
      final c = sBlok.getRangeByIndex(5, i + 1);
      c.setText(hBlok[i]);
      c.cellStyle.bold = true;
      c.cellStyle.backColor = '#1B5E20';
      c.cellStyle.fontColor = '#FFFFFF';
      sBlok.getRangeByIndex(5, i + 1).columnWidth = 16;
    }
    int r1 = 6;
    for (final l in logs) {
      final bt = blokTargets.where((b) => b.blok == l.blok).cast<BlokTargetRawat?>().firstOrNull;
      final sisaTebas = bt == null ? 0.0 : (bt.targetTebasHa - (bt.realHiTebasHa + l.tebasHariIniHa)).clamp(0.0, 999999.0);
      final sisaPrun = bt == null ? 0 : (bt.targetPruningPokok - (bt.realHiPruningPokok + l.pruningHariIniPokok)).clamp(0, 99999999);
      final vals = [
        l.blok,
        l.jenisPekerjaan,
        l.realHiHa.toStringAsFixed(2),
        l.realShiHa(l.realHiHa).toStringAsFixed(2),
        l.realisasiPupukKg.toStringAsFixed(1),
        sisaTebas.toStringAsFixed(2),
        '$sisaPrun',
      ];
      for (int c = 0; c < vals.length; c++) {
        sBlok.getRangeByIndex(r1, c + 1).setText(vals[c]);
        sBlok.getRangeByIndex(r1, c + 1).cellStyle.borders.all.lineStyle = xlsio.LineStyle.thin;
      }
      r1++;
    }

    // Sheet 2: Rekapan Mingguan
    final sMinggu = wb.worksheets.addWithName('REKAP_MINGGUAN');
    _kop(sMinggu, logoBytes, kopAfdeling, 'REKAPAN MINGGUAN RAWAT', 5);
    final Map<String, List<LogPekerjaanRawat>> perMinggu = {};
    for (final l in logs) {
      final dt = DateTime.tryParse(l.tanggal) ?? DateTime.now();
      final mingguKe = 'Minggu ${((dt.day - 1) ~/ 7) + 1} (${dt.month}/${dt.year})';
      perMinggu.putIfAbsent(mingguKe, () => []).add(l);
    }
    final hM = ['Periode Minggu', 'Jumlah Entri', 'Total Real HI (Ha)', 'Total Pupuk (Kg)', 'Total Tebas (Ha)'];
    for (int i = 0; i < hM.length; i++) {
      final c = sMinggu.getRangeByIndex(5, i + 1);
      c.setText(hM[i]);
      c.cellStyle.bold = true;
      c.cellStyle.backColor = '#1B5E20';
      c.cellStyle.fontColor = '#FFFFFF';
      sMinggu.getRangeByIndex(5, i + 1).columnWidth = 18;
    }
    int r2 = 6;
    perMinggu.forEach((periode, list) {
      final rowVals = [
        periode,
        '${list.length}',
        list.fold(0.0, (s, x) => s + x.realHiHa).toStringAsFixed(2),
        list.fold(0.0, (s, x) => s + x.realisasiPupukKg).toStringAsFixed(1),
        list.fold(0.0, (s, x) => s + x.tebasHariIniHa).toStringAsFixed(2),
      ];
      for (int c = 0; c < rowVals.length; c++) {
        sMinggu.getRangeByIndex(r2, c + 1).setText(rowVals[c]);
        sMinggu.getRangeByIndex(r2, c + 1).cellStyle.borders.all.lineStyle = xlsio.LineStyle.thin;
      }
      r2++;
    });

    // Sheet 3: Rekapan Bulanan
    final sBulan = wb.worksheets.addWithName('REKAP_BULANAN');
    _kop(sBulan, logoBytes, kopAfdeling, 'REKAPAN BULANAN RAWAT', 5);
    final Map<String, List<LogPekerjaanRawat>> perBulan = {};
    for (final l in logs) {
      final dt = DateTime.tryParse(l.tanggal) ?? DateTime.now();
      final blnKey = DateFormat('MMMM yyyy').format(dt);
      perBulan.putIfAbsent(blnKey, () => []).add(l);
    }
    final hB = ['Bulan', 'Jumlah Entri', 'Total Real HI (Ha)', 'Total Pupuk (Kg)', 'Total Pruning (Pkk)'];
    for (int i = 0; i < hB.length; i++) {
      final c = sBulan.getRangeByIndex(5, i + 1);
      c.setText(hB[i]);
      c.cellStyle.bold = true;
      c.cellStyle.backColor = '#1B5E20';
      c.cellStyle.fontColor = '#FFFFFF';
      sBulan.getRangeByIndex(5, i + 1).columnWidth = 18;
    }
    int r3 = 6;
    perBulan.forEach((bln, list) {
      final rowVals = [
        bln,
        '${list.length}',
        list.fold(0.0, (s, x) => s + x.realHiHa).toStringAsFixed(2),
        list.fold(0.0, (s, x) => s + x.realisasiPupukKg).toStringAsFixed(1),
        '${list.fold(0, (s, x) => s + x.pruningHariIniPokok)}',
      ];
      for (int c = 0; c < rowVals.length; c++) {
        sBulan.getRangeByIndex(r3, c + 1).setText(rowVals[c]);
        sBulan.getRangeByIndex(r3, c + 1).cellStyle.borders.all.lineStyle = xlsio.LineStyle.thin;
      }
      r3++;
    });

    final bytes = wb.saveAsStream();
    wb.dispose();
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/Rekap_Rawat_$tglNow.xlsx');
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  static void _kop(xlsio.Worksheet s, Uint8List? logo, String kop, String judul, int cols) {
    if (logo != null) {
      final pic = s.pictures.addStream(1, 1, logo);
      pic.height = 48;
      pic.width = 48;
    }
    s.getRangeByIndex(1, 2, 1, cols).merge();
    s.getRangeByIndex(1, 2).setText(kop);
    s.getRangeByIndex(1, 2).cellStyle.bold = true;
    s.getRangeByIndex(2, 2, 2, cols).merge();
    s.getRangeByIndex(2, 2).setText(judul);
  }
}
