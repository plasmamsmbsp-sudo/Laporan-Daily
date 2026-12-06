import 'dart:convert';

class AbsensiKaryawan {
  String id;
  String nama;
  String jabatan;
  String kategori; // Hadir, Cuti, Sakit, Alpha, atau kategori tambahan
  String keterangan;

  AbsensiKaryawan({
    required this.id,
    required this.nama,
    this.jabatan = 'Karyawan Rawat',
    this.kategori = 'Hadir',
    this.keterangan = '',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'nama': nama,
        'jabatan': jabatan,
        'kategori': kategori,
        'keterangan': keterangan,
      };

  factory AbsensiKaryawan.fromJson(Map<String, dynamic> j) => AbsensiKaryawan(
        id: j['id'] ?? '',
        nama: j['nama'] ?? '',
        jabatan: j['jabatan'] ?? 'Karyawan Rawat',
        kategori: j['kategori'] ?? 'Hadir',
        keterangan: j['keterangan'] ?? '',
      );
}

class KemandoranAbsensi {
  String id;
  String namaKemandoran;
  String afdeling;
  List<String> kategoriAbsensi;
  List<AbsensiKaryawan> anggota;

  KemandoranAbsensi({
    required this.id,
    required this.namaKemandoran,
    required this.afdeling,
    List<String>? kategoriAbsensi,
    List<AbsensiKaryawan>? anggota,
  })  : kategoriAbsensi = kategoriAbsensi ?? ['Hadir', 'Sakit', 'Cuti', 'Alpha', 'Izin'],
        anggota = anggota ?? [];

  Map<String, dynamic> toJson() => {
        'id': id,
        'namaKemandoran': namaKemandoran,
        'afdeling': afdeling,
        'kategoriAbsensi': kategoriAbsensi,
        'anggota': anggota.map((e) => e.toJson()).toList(),
      };

  factory KemandoranAbsensi.fromJson(Map<String, dynamic> j) => KemandoranAbsensi(
        id: j['id'] ?? '',
        namaKemandoran: j['namaKemandoran'] ?? '',
        afdeling: j['afdeling'] ?? 'Afdeling Plasma BSP',
        kategoriAbsensi: List<String>.from(j['kategoriAbsensi'] ?? ['Hadir', 'Sakit', 'Cuti', 'Alpha', 'Izin']),
        anggota: (j['anggota'] as List? ?? []).map((e) => AbsensiKaryawan.fromJson(e)).toList(),
      );
}

class BlokTargetRawat {
  String blok;
  double luasHa;
  int sph;
  int jumlahPokok;
  // Target per bulan crash program
  double targetTebasHa;
  int targetPruningPokok;
  // Realisasi HI sebelumnya (sebelum entri hari ini)
  double realHiTebasHa;
  int realHiPruningPokok;
  // Rekomendasi pupuk (kg)
  double rekomendasiPupukKg;

  BlokTargetRawat({
    required this.blok,
    required this.luasHa,
    required this.sph,
    required this.jumlahPokok,
    this.targetTebasHa = 0,
    this.targetPruningPokok = 0,
    this.realHiTebasHa = 0,
    this.realHiPruningPokok = 0,
    this.rekomendasiPupukKg = 0,
  });

  Map<String, dynamic> toJson() => {
        'blok': blok,
        'luasHa': luasHa,
        'sph': sph,
        'jumlahPokok': jumlahPokok,
        'targetTebasHa': targetTebasHa,
        'targetPruningPokok': targetPruningPokok,
        'realHiTebasHa': realHiTebasHa,
        'realHiPruningPokok': realHiPruningPokok,
        'rekomendasiPupukKg': rekomendasiPupukKg,
      };

  factory BlokTargetRawat.fromJson(Map<String, dynamic> j) => BlokTargetRawat(
        blok: j['blok'] ?? '',
        luasHa: (j['luasHa'] ?? 0).toDouble(),
        sph: j['sph'] ?? 136,
        jumlahPokok: j['jumlahPokok'] ?? 0,
        targetTebasHa: (j['targetTebasHa'] ?? 0).toDouble(),
        targetPruningPokok: j['targetPruningPokok'] ?? 0,
        realHiTebasHa: (j['realHiTebasHa'] ?? 0).toDouble(),
        realHiPruningPokok: j['realHiPruningPokok'] ?? 0,
        rekomendasiPupukKg: (j['rekomendasiPupukKg'] ?? 0).toDouble(),
      );
}

class LogPekerjaanRawat {
  String id;
  String tanggal; // yyyy-MM-dd
  String kopAfdeling;
  String jenisPekerjaan; // Chemis Gawangan, CPT, Oles Anak Kayu, Pemupukan
  String blok;
  double realHiHa; // Realisasi HI hari ini (Ha)
  int realHiPokok;
  double realHiKg;

  // Data Pupuk
  String jenisPupuk;
  int sph;
  double luasBlokHa;
  int pokokBlok;
  double rekomendasiKg;
  double realisasiPupukHa;
  int realisasiPupukPokok;
  double realisasiPupukKg;

  // Crash Program (tambahan hari ini)
  double tebasHariIniHa;
  int pruningHariIniPokok;

  LogPekerjaanRawat({
    required this.id,
    required this.tanggal,
    required this.kopAfdeling,
    required this.jenisPekerjaan,
    required this.blok,
    this.realHiHa = 0,
    this.realHiPokok = 0,
    this.realHiKg = 0,
    this.jenisPupuk = 'NPK 13.6.27',
    this.sph = 136,
    this.luasBlokHa = 0,
    this.pokokBlok = 0,
    this.rekomendasiKg = 0,
    this.realisasiPupukHa = 0,
    this.realisasiPupukPokok = 0,
    this.realisasiPupukKg = 0,
    this.tebasHariIniHa = 0,
    this.pruningHariIniPokok = 0,
  });

  // Real SHI otomatis (HI + kumulatif sebelumnya)
  double realShiHa(double akumulasiSebelumnyaHa) => akumulasiSebelumnyaHa + realHiHa;
  int realShiPokok(int akumulasiSebelumnyaPokok) => akumulasiSebelumnyaPokok + realHiPokok;
  double realShiKg(double akumulasiSebelumnyaKg) => akumulasiSebelumnyaKg + realHiKg;

  // Penggunaan material standar per Ha (berlaku untuk pekerjaan berbasis material/chemis)
  Map<String, double> hitungMaterial(double haDihitung) {
    final bool pakaiMaterial = jenisPekerjaan != 'Pemupukan';
    final double f = pakaiMaterial ? haDihitung : 0.0;
    return {
      'Paraquat (0,5 Ltr/Ha)': f * 0.5,
      'Glifosat (0,6 Ltr/Ha)': f * 0.6,
      'Metil M. (0,03 kg/Ha)': f * 0.03,
      'Starlon (0,1 Ltr/Ha)': f * 0.1,
      'Solar (1,9 Ltr/Ha)': f * 1.9,
    };
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'tanggal': tanggal,
        'kopAfdeling': kopAfdeling,
        'jenisPekerjaan': jenisPekerjaan,
        'blok': blok,
        'realHiHa': realHiHa,
        'realHiPokok': realHiPokok,
        'realHiKg': realHiKg,
        'jenisPupuk': jenisPupuk,
        'sph': sph,
        'luasBlokHa': luasBlokHa,
        'pokokBlok': pokokBlok,
        'rekomendasiKg': rekomendasiKg,
        'realisasiPupukHa': realisasiPupukHa,
        'realisasiPupukPokok': realisasiPupukPokok,
        'realisasiPupukKg': realisasiPupukKg,
        'tebasHariIniHa': tebasHariIniHa,
        'pruningHariIniPokok': pruningHariIniPokok,
      };

  factory LogPekerjaanRawat.fromJson(Map<String, dynamic> j) => LogPekerjaanRawat(
        id: j['id'] ?? '',
        tanggal: j['tanggal'] ?? '',
        kopAfdeling: j['kopAfdeling'] ?? 'PT Kencana Agri - Afdeling Plasma BSP',
        jenisPekerjaan: j['jenisPekerjaan'] ?? 'Chemis Gawangan',
        blok: j['blok'] ?? 'BLOK A01',
        realHiHa: (j['realHiHa'] ?? 0).toDouble(),
        realHiPokok: j['realHiPokok'] ?? 0,
        realHiKg: (j['realHiKg'] ?? 0).toDouble(),
        jenisPupuk: j['jenisPupuk'] ?? 'NPK',
        sph: j['sph'] ?? 136,
        luasBlokHa: (j['luasBlokHa'] ?? 0).toDouble(),
        pokokBlok: j['pokokBlok'] ?? 0,
        rekomendasiKg: (j['rekomendasiKg'] ?? 0).toDouble(),
        realisasiPupukHa: (j['realisasiPupukHa'] ?? 0).toDouble(),
        realisasiPupukPokok: j['realisasiPupukPokok'] ?? 0,
        realisasiPupukKg: (j['realisasiPupukKg'] ?? 0).toDouble(),
        tebasHariIniHa: (j['tebasHariIniHa'] ?? 0).toDouble(),
        pruningHariIniPokok: j['pruningHariIniPokok'] ?? 0,
      );
}

String encodeRawatList(List<dynamic> list) => jsonEncode(list.map((e) => e.toJson()).toList());
