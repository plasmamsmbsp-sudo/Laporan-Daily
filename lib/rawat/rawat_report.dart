import 'package:share_plus/share_plus.dart';
import 'rawat_models.dart';

class RawatReport {
  static String buatLaporanWaHarian({
    required String tanggal,
    required String kopAfdeling,
    required List<LogPekerjaanRawat> logsHariIni,
    required List<KemandoranAbsensi> kemandoranList,
    required List<BlokTargetRawat> blokTargets,
  }) {
    final sb = StringBuffer();
    sb.writeln('*LAPORAN HARIAN REALISASI RAWAT*');
    sb.writeln('Tanggal : $tanggal');
    sb.writeln('Kop/Afd : $kopAfdeling');
    sb.writeln('----------------------------------');

    sb.writeln('*1. ABSENSI PER KEMANDORAN*');
    for (final k in kemandoranList) {
      final rekapKat = <String, int>{};
      for (final kat in k.kategoriAbsensi) {
        rekapKat[kat] = 0;
      }
      for (final ang in k.anggota) {
        rekapKat[ang.kategori] = (rekapKat[ang.kategori] ?? 0) + 1;
      }
      final ringkas = rekapKat.entries.map((e) => '${e.key}: ${e.value}').join(', ');
      sb.writeln('- ${k.namaKemandoran} (Total ${k.anggota.length}): $ringkas');
    }

    sb.writeln('\n*2. PEKERJAAN & MATERIAL HI/SHI*');
    double totalHaHi = 0;
    double totalPupukKg = 0;
    for (final log in logsHariIni) {
      totalHaHi += log.realHiHa;
      totalPupukKg += log.realisasiPupukKg;
      final mat = log.hitungMaterial(log.realHiHa);
      sb.writeln('• Blok ${log.blok} | ${log.jenisPekerjaan}');
      sb.writeln('  Real HI: ${log.realHiHa.toStringAsFixed(2)} Ha | Real SHI: ${log.realShiHa(log.realHiHa).toStringAsFixed(2)} Ha');
      if (log.jenisPekerjaan != 'Pemupukan') {
        sb.writeln(
            '  Mat: Paraquat ${mat['Paraquat (0,5 Ltr/Ha)']!.toStringAsFixed(2)}L, '
            'Glifosat ${mat['Glifosat (0,6 Ltr/Ha)']!.toStringAsFixed(2)}L, '
            'Metil ${mat['Metil M. (0,03 kg/Ha)']!.toStringAsFixed(3)}kg, '
            'Starlon ${mat['Starlon (0,1 Ltr/Ha)']!.toStringAsFixed(2)}L, '
            'Solar ${mat['Solar (1,9 Ltr/Ha)']!.toStringAsFixed(2)}L');
      } else {
        sb.writeln(
            '  Pupuk ${log.jenisPupuk} | SPH ${log.sph} | Luas ${log.luasBlokHa} Ha | Pkk ${log.pokokBlok} | '
            'Rek ${log.rekomendasiKg} kg | Real ${log.realisasiPupukHa} Ha / ${log.realisasiPupukPokok} pkk / ${log.realisasiPupukKg} kg');
      }
    }

    sb.writeln('\n*3. CRASH PROGRAM PER BLOK*');
    for (final bt in blokTargets) {
      final shiTebas = bt.realHiTebasHa + logsHariIni.where((x) => x.blok == bt.blok).fold(0.0, (s, x) => s + x.tebasHariIniHa);
      final sisaTebas = (bt.targetTebasHa - shiTebas).clamp(0.0, 999999.0);
      final shiPrun = bt.realHiPruningPokok + logsHariIni.where((x) => x.blok == bt.blok).fold(0, (s, x) => s + x.pruningHariIniPokok);
      final sisaPrun = (bt.targetPruningPokok - shiPrun).clamp(0, 99999999);
      sb.writeln(
          '- ${bt.blok}: Tebas Target ${bt.targetTebasHa} Ha, SHI ${shiTebas.toStringAsFixed(2)} Ha, Sisa ${sisaTebas.toStringAsFixed(2)} Ha | '
          'Pruning Target ${bt.targetPruningPokok} Pkk, SHI $shiPrun Pkk, Sisa $sisaPrun Pkk');
    }

    sb.writeln('\nTotal Real HI: ${totalHaHi.toStringAsFixed(2)} Ha | Total Pupuk: ${totalPupukKg.toStringAsFixed(1)} kg');
    return sb.toString();
  }

  static String buatPosterHarian({
    required String tanggal,
    required String kopAfdeling,
    required List<LogPekerjaanRawat> logsHariIni,
    required List<KemandoranAbsensi> kemandoranList,
  }) {
    int totalAnggota = kemandoranList.fold(0, (s, k) => s + k.anggota.length);
    int totalHadir = kemandoranList.fold(
      0,
      (s, k) => s + k.anggota.where((a) => a.kategori.toLowerCase() == 'hadir').length,
    );
    double totalHi = logsHariIni.fold(0.0, (s, l) => s + l.realHiHa);
    double totalShi = logsHariIni.fold(0.0, (s, l) => s + l.realShiHa(l.realHiHa));

    return '╔══════════════════════════════╗\n'
        '   POSTER HARIAN HI / SHI RAWAT\n'
        '╚══════════════════════════════╝\n'
        '🏢 $kopAfdeling\n'
        '📅 Tanggal : $tanggal\n'
        '──────────────────────────────\n'
        '👥 Kehadiran : $totalHadir / $totalAnggota Karyawan\n'
        '🌱 Realisasi HI  : ${totalHi.toStringAsFixed(2)} Ha\n'
        '📈 Realisasi SHI : ${totalShi.toStringAsFixed(2)} Ha\n'
        '📋 Aktivitas   : ${logsHariIni.length} Entri Pekerjaan\n'
        '──────────────────────────────\n'
        'Tetap Utamakan Keselamatan & Mutu Rawat!';
  }

  static Future<void> shareTeks(String teks, String judul) async {
    await Share.share(teks, subject: judul);
  }
}
