import 'package:intl/intl.dart';
import '../models/ops_models.dart';

class WaFormatterService {
  static String fmtNum(double val, {int maxDec = 2}) {
    if (val == 0) return '0';
    final formatter = NumberFormat.decimalPattern('id_ID');
    formatter.maximumFractionDigits = maxDec;
    formatter.minimumFractionDigits = 0;
    return formatter.format(val);
  }

  static String generateWhatsAppText(RealisasiLaporan data) {
        switch (data.jenisTemplate) {
      case JenisTemplate.panenDual:
        return _formatPanenDual(data);
      case JenisTemplate.singleTarget:
        return _formatSingleTarget(data);
      case JenisTemplate.multiSubTarget:
        return _formatMultiSubTarget(data);
      case JenisTemplate.lhpPanen:
        return _formatLhpPanen(data);
      case JenisTemplate.restanPanen:
        return _formatRestanPanen(data);
      case JenisTemplate.lhpRestanGabungan:      // <-- TAMBAHKAN 2 BARIS INI
        return _formatLhpRestanGabungan(data); // <--
        }
    

  // FORMAT 4: LAPORAN HARIAN PANEN (LHP)
  static String _formatLhpPanen(RealisasiLaporan data) {
    final hari = DateFormat('EEEE', 'id_ID').format(data.tanggal).toLowerCase();
    final tgl = DateFormat('dd-MM-yyyy').format(data.tanggal);

    final totalJjg =
        data.blokLhpList.fold<int>(0, (sum, b) => sum + b.totalJjg);
    final totalBrndl =
        data.blokLhpList.fold<double>(0, (sum, b) => sum + b.totalBrndl);
    final totalHk = data.blokLhpList.fold<int>(0, (sum, b) => sum + b.totalHk);

    final kopClean = data.koperasi
        .replaceAll('KOP.', '')
        .replaceAll('KOP', '')
        .trim();

    final sb = StringBuffer();
    sb.writeln('Laporan harian panen (LHP)');
    sb.writeln('Hari/Tgl : $hari $tgl');
    sb.writeln('Hasil panen :${totalJjg}jg');
    sb.writeln('Hasil brndl :${fmtNum(totalBrndl)}kg');
    sb.writeln('Hk :$totalHk');
    sb.writeln('');
    sb.writeln('');
    sb.writeln('Kop :$kopClean');
    sb.writeln('');

    bool scoutHeaderShown = false;

    for (final blok in data.blokLhpList) {
      if (blok.isScoutHarvesting && !scoutHeaderShown) {
        sb.writeln('(Scout harvesting)');
        scoutHeaderShown = true;
      }
      sb.writeln('Blok :${blok.kodeBlok}');
      sb.writeln('Jjg :${blok.totalJjg}');
      sb.writeln('Hk :${blok.totalHk}');
      sb.writeln('Ha :${fmtNum(blok.totalHa)}');
      sb.writeln('                   Jjg     Ha     Brndl');

      for (int i = 0; i < blok.pemanenList.length; i++) {
        final p = blok.pemanenList[i];
        final namaPad = '${i + 1}.${p.nama}'.padRight(13);
        final jjgPad = '${p.jjg}'.padRight(7);
        final haPad = fmtNum(p.ha).padRight(9);
        final brndlStr = p.brndl > 0 ? '${fmtNum(p.brndl)}kg' : '';
        sb.writeln('$namaPad:$jjgPad$haPad$brndlStr'.trimRight());
      }
      sb.writeln('');
      sb.writeln('');
    }

    if (data.catatan.isNotEmpty) {
      sb.writeln('Catatan: ${data.catatan}');
    }
    return sb.toString().trim();
  }

  // FORMAT 5: RESTAN DAN PANEN
  static String _formatRestanPanen(RealisasiLaporan data) {
    final r = data.restanData ?? RestanData();
    final hari = DateFormat('EEEE', 'id_ID').format(data.tanggal);
    final hariCap = hari[0].toUpperCase() + hari.substring(1);
    final tgl = DateFormat('dd-MM-yyyy').format(data.tanggal);
    final kopClean = data.koperasi
        .replaceAll('KOP.', '')
        .replaceAll('KOP', '')
        .trim();

    final kmrnKgStr =
        r.restanKmrnKg > 0 ? '${fmtNum(r.restanKmrnKg)}kg' : ' - kg';
    final kirimJjgStr = r.totalKirimJjg > 0 ? '${r.totalKirimJjg}' : '-';
    final kirimKgStr =
        r.totalKirimKg > 0 ? '${fmtNum(r.totalKirimKg)}kg' : '- kg';

    final sb = StringBuffer();
    sb.writeln('Restan dan panen ');
    sb.writeln('Hari/Tgl : $hariCap, $tgl');
    sb.writeln('');
    sb.writeln('');
    sb.writeln('Kop :$kopClean');
    sb.writeln('');
    sb.writeln('Restan kmrn :${r.restanKmrnJjg} jjg ($kmrnKgStr)');
    sb.writeln('Panen HI    : ${r.panenHiJjg} jjg (${fmtNum(r.panenHiKg)}kg)');
    sb.writeln('');
    sb.writeln('Kirim Hi : $kirimJjgStr jjg ($kirimKgStr)');
    if (r.kirimList.isEmpty) {
      sb.writeln('• Blok : .... Jjg ... /est ...');
    } else {
      for (final k in r.kirimList) {
        sb.writeln('• Blok : ${k.blok} Jjg ${k.jjg} /est ${fmtNum(k.kg)}kg');
      }
    }
    sb.writeln('');
    sb.writeln('Restan Hi : ${r.restanHiJjg}jjg (${fmtNum(r.restanHiKg)}kg)');
    sb.writeln('Brondol : ${fmtNum(r.brondolKg)}kg');
    sb.writeln('');
    sb.writeln('');
    sb.writeln('√ Blok restan :');
    sb.writeln('');
    for (int i = 0; i < r.blokRestanList.length; i++) {
      final b = r.blokRestanList[i];
      final numPad = '${i + 1}.${b.blok}'.padRight(11);
      sb.writeln('  $numPad=${b.jjg} jjg (${fmtNum(b.kg)} kg)');
    }
    sb.writeln('');
    sb.writeln('');
    sb.writeln('√ Restan terminal = ${r.totalTerminalJjg} jjg');
    for (int i = 0; i < r.terminalRestanList.length; i++) {
      final t = r.terminalRestanList[i];
      sb.writeln('  ${i + 1}.${t.blok} = ${t.jjg}jjg');
    }

    if (data.catatan.isNotEmpty) {
      sb.writeln('\nCatatan: ${data.catatan}');
    }
    return sb.toString().trim();
  }

  // FORMAT 1: PANEN TARGET
  static String _formatPanen(RealisasiLaporan data) {
    final tgl = DateFormat('dd/MM/yyyy').format(data.tanggal);
    final sb = StringBuffer();
    sb.writeln('*TGL. $tgl*');
    sb.writeln('*_${data.koperasi}_*');
    sb.writeln('MANDOR : ${data.mandor}');
    sb.writeln('ACT.          : ${data.namaAktivitas.toUpperCase()}');
    sb.writeln('');

    for (int i = 0; i < data.items.length; i++) {
      final item = data.items[i];
      final isTonase = item.satuan.toLowerCase() == 'ton';

      sb.writeln('${i + 1}. TARGET : ${item.subJudul.toUpperCase()}');
      sb.writeln('');
      sb.writeln(
          'Target bln ${item.periodeLabel}     : ${fmtNum(item.targetBulan)} ${item.satuan}');
      sb.writeln(
          'Hari kerja efektif   : ${fmtNum(item.hariKerjaEfektif)}');
      sb.writeln(
          'Target/hari            : ${fmtNum(item.targetPerHari)} ${item.satuan.toLowerCase()}');
      if (isTonase && item.bjr != null) {
        sb.writeln('Bjr : ${fmtNum(item.bjr!)}');
      }
      sb.writeln('≠=================');
      sb.writeln(
          'Target     SHI  : ${fmtNum(item.targetShi)} ${item.satuan.toLowerCase()}');
      sb.writeln('');
      sb.writeln(
          'Actual       HI   : ${fmtNum(item.actualHi)} ${item.satuan.toLowerCase()}');
      sb.writeln(
          '                 SHI  : ${fmtNum(item.actualShi)} ${item.satuan}');
      if (isTonase) {
        sb.writeln('                 Jjg  HI : ${item.jjgHi ?? 0} jjg');
        sb.writeln('                 Jjg SHI : ${item.jjgShi ?? 0} jjg');
      }
      sb.writeln(
          'Achiev.            : ${fmtNum(item.achievement, maxDec: 1)}%');
      sb.writeln('==================');
      sb.writeln(
          'Sisa Target      : ${fmtNum(item.sisaTarget)} ${item.satuan.toLowerCase()}');
      sb.writeln('Sisa Hari          : ${fmtNum(item.sisaHari)}');
      if (isTonase) {
        sb.writeln(
            'Target Actual SHI/Hari: ${fmtNum(item.targetActualPerHari)} ${item.satuan.toLowerCase()}');
      }
      if (i < data.items.length - 1) {
        sb.writeln('  -------------------------------------');
        sb.writeln('');
      }
    }

    if (data.catatan.isNotEmpty) {
      sb.writeln('\nCatatan: ${data.catatan}');
    }
    return sb.toString().trim();
  }

  // FORMAT 2: PEMUPUKAN / SINGLE TARGET
  static String _formatPemupukanOrSingle(RealisasiLaporan data) {
    final tgl = DateFormat('dd/MM/yyyy').format(data.tanggal);
    final item = data.items.first;
    final sb = StringBuffer();

    sb.writeln('${data.koperasi} ');
    sb.writeln('Mandor : ${data.mandor}');
    sb.writeln('Act : ${data.namaAktivitas}');
    sb.writeln('*Tgl $tgl*');
    sb.writeln(
        'Target  Bln ${item.periodeLabel}  : ${fmtNum(item.targetBulan)} ${item.satuan}');
    sb.writeln(
        'Hari kerja efektif   : ${fmtNum(item.hariKerjaEfektif)}');
    sb.writeln(
        ' Target/hari       : ${fmtNum(item.targetPerHari)} ${item.satuan}');
    sb.writeln('≠=================');
    sb.writeln(
        'Target     SHI  : ${fmtNum(item.targetShi)} ${item.satuan}');
    sb.writeln(
        'Actual       HI  : ${fmtNum(item.actualHi)} ${item.satuan}');
    sb.writeln(
        '                 SHI  : ${fmtNum(item.actualShi)} ${item.satuan}');
    sb.writeln(
        'Ach.                 : ${fmtNum(item.achievement, maxDec: 0)}%');
    sb.writeln('==================');
    sb.writeln(
        'Sisa Target      : ${fmtNum(item.sisaTarget)} ${item.satuan} ');
    sb.writeln('Sisa Hari          : ${fmtNum(item.sisaHari)}');

    if (data.catatan.isNotEmpty) {
      sb.writeln('\nCatatan: ${data.catatan}');
    }
    return sb.toString().trim();
  }

  // FORMAT 3: CHEMIS MULTI SUB
  static String _formatChemisMulti(RealisasiLaporan data) {
    final tgl = DateFormat('dd-MM-yyyy').format(data.tanggal);
    final sb = StringBuffer();

    sb.writeln(data.koperasi);
    sb.writeln('Mandor :  ${data.mandor}');
    sb.writeln('Tgl : $tgl');

    for (int i = 0; i < data.items.length; i++) {
      final item = data.items[i];
      final hasSchedule = item.targetShi > 0 || item.sisaHari > 0;

      sb.writeln('*${data.namaAktivitas} : ${item.subJudul}*');
      sb.writeln('');
      sb.writeln(
          'Target bln ${item.periodeLabel}     : ${fmtNum(item.targetBulan)} ${item.satuan}');
      final ket = item.ketHari.isNotEmpty ? ' ${item.ketHari}' : '';
      sb.writeln(
          'Hari kerja efektif   : ${fmtNum(item.hariKerjaEfektif)}$ket');
      sb.writeln(
          'Target/hari             : ${fmtNum(item.targetPerHari)} ${item.satuan.toLowerCase()}');
      sb.writeln('-----------------------------');
      sb.writeln(
          'Target     SHI  : ${hasSchedule ? fmtNum(item.targetShi) : '-'} ${item.satuan.toLowerCase()}');
      sb.writeln('');
      sb.writeln(
          'Actual       HI   : ${fmtNum(item.actualHi)} ${item.satuan.toLowerCase()}');
      sb.writeln(
          '                 SHI  : ${fmtNum(item.actualShi)} ${item.satuan}');
      sb.writeln(
          'Achiev.            : ${hasSchedule ? '${fmtNum(item.achievement, maxDec: 0)}%' : '%'}');
      sb.writeln('------------------------------');
      sb.writeln(
          'Sisa Target      : ${fmtNum(item.sisaTarget)} ${item.satuan}');
      sb.writeln(
          'Sisa Hari          : ${hasSchedule ? fmtNum(item.sisaHari) : '-'} hari');
      sb.writeln(
          'Target Actual : ${hasSchedule ? fmtNum(item.targetActualPerHari) : '-'} ${item.satuan}/ Hari');

      if (i < data.items.length - 1) {
        sb.writeln('=========================');
      }
    }

    if (data.catatan.isNotEmpty) {
      sb.writeln('\nCatatan: ${data.catatan}');
    }
    return sb.toString().trim();
  }
}
