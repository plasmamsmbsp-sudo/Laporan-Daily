import 'dart:io';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'addon_models.dart';

class AddonExportReport {
  static String _csvCell(String v) => '"${v.replaceAll('"', '""')}"';

  static double hitungShiHa({
    required List<AddonPekerjaanLog> allLogs,
    required String blok,
    required String tanggal,
    required double currentHi,
  }) {
    final prev = allLogs
        .where((x) =>
            x.blok.toUpperCase() == blok.toUpperCase() &&
            x.tanggal.compareTo(tanggal) <= 0)
        .fold<double>(0.0, (sum, x) => sum + x.realHiHa);
    return prev + currentHi;
  }

  static String buatLaporanWaHarian({
    required String tanggal,
    required String kopAfdeling,
    required List<AddonPekerjaanLog> allLogs,
    required List<AddonKemandoran> kemandoranList,
    required List<AddonTargetBlok> targets,
  }) {
    final logsHari = allLogs.where((x) => x.tanggal == tanggal).toList();
    final sb = StringBuffer();

    sb.writeln('*LAPORAN WA HARIAN REALISASI RAWAT*');
    sb.writeln('Tanggal     : $tanggal');
    sb.writeln('Kop/Afdeling: $kopAfdeling');
    sb.writeln('====================================');

    sb.writeln('*ABSENSI PER KEMANDORAN*');
    for (final k in kemandoranList) {
      final mapKat = <String, int>{};
      for (final kat in k.kategoriList) {
        mapKat[kat] = 0;
      }
      for (final a in k.anggota) {
        mapKat[a.kategori] = (mapKat[a.kategori] ?? 0) + 1;
      }
      final ringkas = mapKat.entries.map((e) => '${e.key}:${e.value}').join(', ');
      sb.writeln('- ${k.nama} (${k.anggota.length} org): $ringkas');
    }

    sb.writeln('\n*PEKERJAAN, MATERIAL & PUPUK*');
    for (final l in logsHari) {
      final shiHa = hitungShiHa(
        allLogs: allLogs,
        blok: l.blok,
        tanggal: l.tanggal,
        currentHi: 0,
      );
      final matHi = l.hitungMaterialDariHa(l.realHiHa);
      final matShi = l.hitungMaterialDariHa(shiHa);

      sb.writeln('• *${l.blok}* | ${l.jenisPekerjaan}');
      sb.writeln('  Real HI: ${l.realHiHa.toStringAsFixed(2)} Ha | Real SHI: ${shiHa.toStringAsFixed(2)} Ha');

      if (l.pakaiMaterialChemis) {
        sb.writeln(
            '  Mat HI  : Paraquat ${matHi['Paraquat (0,5 Ltr/Ha)']!.toStringAsFixed(2)}L, '
            'Glifosat ${matHi['Glifosat (0,6 Ltr/Ha)']!.toStringAsFixed(2)}L, '
            'Metil M. ${matHi['Metil M. (0,03 kg/Ha)']!.toStringAsFixed(3)}kg, '
            'Starlon ${matHi['Starlon (0,1 Ltr/Ha)']!.toStringAsFixed(2)}L, '
            'Solar ${matHi['Solar (1,9 Ltr/Ha)']!.toStringAsFixed(2)}L');
        sb.writeln(
            '  Mat SHI : Paraquat ${matShi['Paraquat (0,5 Ltr/Ha)']!.toStringAsFixed(2)}L, '
            'Glifosat ${matShi['Glifosat (0,6 Ltr/Ha)']!.toStringAsFixed(2)}L, '
            'Metil M. ${matShi['Metil M. (0,03 kg/Ha)']!.toStringAsFixed(3)}kg, '
            'Starlon ${matShi['Starlon (0,1 Ltr/Ha)']!.toStringAsFixed(2)}L, '
            'Solar ${matShi['Solar (1,9 Ltr/Ha)']!.toStringAsFixed(2)}L');
      }

      if (l.jenisPekerjaan == 'Pemupukan' || l.realPupukKg > 0 || l.rekomendasiPupukKg > 0) {
        sb.writeln(
            '  Pupuk   : ${l.jenisPupuk} | SPH ${l.sph} | Luas ${l.luasHa} Ha | Pkk ${l.pokok} | '
            'Rek ${l.rekomendasiPupukKg} kg | Real ${l.realPupukHa} Ha / ${l.realPupukPokok} pkk / ${l.realPupukKg} kg');
      }
    }

    sb.writeln('\n*CRASH PROGRAM (RINCIAN PER BLOK)*');
    for (final t in targets) {
      final realTebasShi = t.realAwalTebasHa +
          allLogs
              .where((x) =>
                  x.blok.toUpperCase() == t.blok.toUpperCase() &&
                  x.tanggal.compareTo(tanggal) <= 0)
              .fold<double>(0.0, (s, x) => s + x.tebasHiHa);
      final sisaTebas = (t.targetTebasBulanHa - realTebasShi).clamp(0.0, 9999999.0);

      final realPrunShi = t.realAwalPruningPokok +
          allLogs
              .where((x) =>
                  x.blok.toUpperCase() == t.blok.toUpperCase() &&
                  x.tanggal.compareTo(tanggal) <= 0)
              .fold<int>(0, (s, x) => s + x.pruningHiPokok);
      final sisaPrun = (t.targetPruningBulanPokok - realPrunShi).clamp(0, 999999999);

      sb.writeln(
          '- ${t.blok}: Tebas Target ${t.targetTebasBulanHa} Ha, SHI ${realTebasShi.toStringAsFixed(2)} Ha, Sisa ${sisaTebas.toStringAsFixed(2)} Ha | '
          'Pruning Target ${t.targetPruningBulanPokok} Pkk, SHI $realPrunShi Pkk, Sisa $sisaPrun Pkk');
    }

    return sb.toString();
  }

  static String buatPosterHarianHiShi({
    required String tanggal,
    required String kopAfdeling,
    required List<AddonPekerjaanLog> allLogs,
    required List<AddonKemandoran> kemandoranList,
  }) {
    final logsHari = allLogs.where((x) => x.tanggal == tanggal).toList();
    final totalAnggota = kemandoranList.fold<int>(0, (s, k) => s + k.anggota.length);
    final totalHadir = kemandoranList.fold<int>(
      0,
      (s, k) => s + k.anggota.where((a) => a.kategori.toLowerCase() == 'hadir').length,
    );
    final hiHa = logsHari.fold<double>(0.0, (s, l) => s + l.realHiHa);
    final shiHa = allLogs
        .where((l) => l.tanggal.compareTo(tanggal) <= 0)
        .fold<double>(0.0, (s, l) => s + l.realHiHa);
    final pupukKg = logsHari.fold<double>(0.0, (s, l) => s + l.realPupukKg);

    return '╔══════════════════════════════╗\n'
        '    POSTER HARIAN HI / SHI\n'
        '╚══════════════════════════════╝\n'
        '🏢 $kopAfdeling\n'
        '📅 Tanggal    : $tanggal\n'
        '──────────────────────────────\n'
        '👷 Absensi HI : $totalHadir / $totalAnggota Hadir\n'
        '🌿 Real HI    : ${hiHa.toStringAsFixed(2)} Ha\n'
        '📈 Real SHI   : ${shiHa.toStringAsFixed(2)} Ha\n'
        '🧪 Pupuk HI   : ${pupukKg.toStringAsFixed(1)} Kg\n'
        '──────────────────────────────\n'
        'Fokus Mutu Rawat & Target Blok!';
  }

  static Future<File> saveExcelRekap({
    required String kopAfdeling,
    required String tanggalAcuan,
    required List<AddonPekerjaanLog> logs,
    required List<AddonTargetBlok> targets,
  }) async {
    final sb = StringBuffer();
    sb.writeln(_csvCell(kopAfdeling));
    sb.writeln(_csvCell('REKAPITULASI RAWAT (PER BLOK, MINGGUAN, BULANAN) - $tanggalAcuan'));
    sb.writeln('');

    // 1. Rekapan per Blok
    sb.writeln('REKAPAN PER BLOK');
    sb.writeln(
        'Blok,Pekerjaan,Real HI (Ha),Real SHI (Ha),Paraquat HI (L),Glifosat HI (L),Metil M HI (kg),Starlon HI (L),Solar HI (L),Pupuk Real (Kg),Sisa Tebas (Ha),Sisa Pruning (Pkk)');
    for (final l in logs) {
      final shiHa = hitungShiHa(allLogs: logs, blok: l.blok, tanggal: l.tanggal, currentHi: 0);
      final mat = l.hitungMaterialDariHa(l.realHiHa);
      AddonTargetBlok? target;
      for (final t in targets) {
        if (t.blok.toUpperCase() == l.blok.toUpperCase()) {
          target = t;
          break;
        }
      }
      final tebasShi = (target?.realAwalTebasHa ?? 0) +
          logs
              .where((x) =>
                  x.blok.toUpperCase() == l.blok.toUpperCase() &&
                  x.tanggal.compareTo(l.tanggal) <= 0)
              .fold<double>(0.0, (s, x) => s + x.tebasHiHa);
      final sisaTebas = ((target?.targetTebasBulanHa ?? 0) - tebasShi).clamp(0.0, 9999999.0);

      final prunShi = (target?.realAwalPruningPokok ?? 0) +
          logs
              .where((x) =>
                  x.blok.toUpperCase() == l.blok.toUpperCase() &&
                  x.tanggal.compareTo(l.tanggal) <= 0)
              .fold<int>(0, (s, x) => s + x.pruningHiPokok);
      final sisaPrun = ((target?.targetPruningBulanPokok ?? 0) - prunShi).clamp(0, 999999999);

      sb.writeln([
        _csvCell(l.blok),
        _csvCell(l.jenisPekerjaan),
        _csvCell(l.realHiHa.toStringAsFixed(2)),
        _csvCell(shiHa.toStringAsFixed(2)),
        _csvCell(mat['Paraquat (0,5 Ltr/Ha)']!.toStringAsFixed(2)),
        _csvCell(mat['Glifosat (0,6 Ltr/Ha)']!.toStringAsFixed(2)),
        _csvCell(mat['Metil M. (0,03 kg/Ha)']!.toStringAsFixed(3)),
        _csvCell(mat['Starlon (0,1 Ltr/Ha)']!.toStringAsFixed(2)),
        _csvCell(mat['Solar (1,9 Ltr/Ha)']!.toStringAsFixed(2)),
        _csvCell(l.realPupukKg.toStringAsFixed(1)),
        _csvCell(sisaTebas.toStringAsFixed(2)),
        _csvCell('$sisaPrun'),
      ].join(','));
    }

    sb.writeln('');

    // 2. Rekapan Mingguan
    sb.writeln('REKAPAN MINGGUAN');
    sb.writeln('Minggu,Jumlah Data,Total Real HI (Ha),Total Pupuk (Kg),Total Tebas (Ha),Total Pruning (Pkk)');
    final Map<String, List<AddonPekerjaanLog>> mingguan = {};
    for (final l in logs) {
      final dt = DateTime.tryParse(l.tanggal) ?? DateTime.now();
      final key = 'Minggu ${((dt.day - 1) ~/ 7) + 1} (${dt.month}/${dt.year})';
      mingguan.putIfAbsent(key, () => []).add(l);
    }
    mingguan.forEach((key, list) {
      sb.writeln([
        _csvCell(key),
        _csvCell('${list.length}'),
        _csvCell(list.fold<double>(0.0, (s, x) => s + x.realHiHa).toStringAsFixed(2)),
        _csvCell(list.fold<double>(0.0, (s, x) => s + x.realPupukKg).toStringAsFixed(1)),
        _csvCell(list.fold<double>(0.0, (s, x) => s + x.tebasHiHa).toStringAsFixed(2)),
        _csvCell('${list.fold<int>(0, (s, x) => s + x.pruningHiPokok)}'),
      ].join(','));
    });

    sb.writeln('');

    // 3. Rekapan Bulanan
    sb.writeln('REKAPAN BULANAN');
    sb.writeln('Bulan,Jumlah Data,Total Real HI (Ha),Total Pupuk (Kg),Total Tebas (Ha),Total Pruning (Pkk)');
    final Map<String, List<AddonPekerjaanLog>> bulanan = {};
    for (final l in logs) {
      final dt = DateTime.tryParse(l.tanggal) ?? DateTime.now();
      final key = DateFormat('yyyy-MM').format(dt);
      bulanan.putIfAbsent(key, () => []).add(l);
    }
    bulanan.forEach((key, list) {
      sb.writeln([
        _csvCell(key),
        _csvCell('${list.length}'),
        _csvCell(list.fold<double>(0.0, (s, x) => s + x.realHiHa).toStringAsFixed(2)),
        _csvCell(list.fold<double>(0.0, (s, x) => s + x.realPupukKg).toStringAsFixed(1)),
        _csvCell(list.fold<double>(0.0, (s, x) => s + x.tebasHiHa).toStringAsFixed(2)),
        _csvCell('${list.fold<int>(0, (s, x) => s + x.pruningHiPokok)}'),
      ].join(','));
    });

    final dir = await getApplicationDocumentsDirectory();
    final safeDate = tanggalAcuan.replaceAll(RegExp(r'[^0-9\-]'), '');
    final file = File('${dir.path}/Rekap_Rawat_$safeDate.csv');
    await file.writeAsString(sb.toString(), flush: true);
    return file;
  }

  static Future<void> bagikanTeks(String teks, String judul) async {
    await Share.share(teks, subject: judul);
  }

  static Future<void> bagikanFile(File file, String caption) async {
    await Share.shareXFiles([XFile(file.path)], text: caption);
  }
}
