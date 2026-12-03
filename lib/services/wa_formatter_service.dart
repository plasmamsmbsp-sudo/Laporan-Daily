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
        return _formatPanen(data);
      case JenisTemplate.singleTarget:
        return _formatPemupukanOrSingle(data);
      case JenisTemplate.multiSubTarget:
        return _formatChemisMulti(data);
    }
  }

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
