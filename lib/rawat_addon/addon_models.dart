import 'dart:convert';

class AddonKaryawan {
  String id;
  String nama;
  String jabatan;
  String kategori;
  String keterangan;

  AddonKaryawan({
    required this.id,
    required this.nama,
    this.jabatan = 'Karyawan Rawat',
    this.kategori = 'Hadir',
    this.keterangan = '',
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'nama': nama,
        'jabatan': jabatan,
        'kategori': kategori,
        'keterangan': keterangan,
      };

  factory AddonKaryawan.fromMap(Map<String, dynamic> m) => AddonKaryawan(
        id: (m['id'] ?? '').toString(),
        nama: (m['nama'] ?? '').toString(),
        jabatan: (m['jabatan'] ?? 'Karyawan Rawat').toString(),
        kategori: (m['kategori'] ?? 'Hadir').toString(),
        keterangan: (m['keterangan'] ?? '').toString(),
      );
}

class AddonKemandoran {
  String id;
  String nama;
  String afdeling;
  List<String> kategoriList;
  List<AddonKaryawan> anggota;

  AddonKemandoran({
    required this.id,
    required this.nama,
    this.afdeling = 'Afdeling Plasma BSP',
    List<String>? kategoriList,
    List<AddonKaryawan>? anggota,
  })  : kategoriList = kategoriList ?? ['Hadir', 'Sakit', 'Cuti', 'Alpha', 'Izin'],
        anggota = anggota ?? [];

  Map<String, dynamic> toMap() => {
        'id': id,
        'nama': nama,
        'afdeling': afdeling,
        'kategoriList': kategoriList,
        'anggota': anggota.map((e) => e.toMap()).toList(),
      };

  factory AddonKemandoran.fromMap(Map<String, dynamic> m) => AddonKemandoran(
        id: (m['id'] ?? '').toString(),
        nama: (m['nama'] ?? '').toString(),
        afdeling: (m['afdeling'] ?? 'Afdeling Plasma BSP').toString(),
        kategoriList: (m['kategoriList'] as List?)?.map((e) => e.toString()).toList() ??
            ['Hadir', 'Sakit', 'Cuti', 'Alpha', 'Izin'],
        anggota: (m['anggota'] as List?)
                ?.map((e) => AddonKaryawan.fromMap(Map<String, dynamic>.from(e as Map)))
                .toList() ??
            [],
      );
}

class AddonTargetBlok {
  String blok;
  int sph;
  double luasHa;
  int jumlahPokok;
  double rekomendasiPupukKg;
  double targetTebasBulanHa;
  int targetPruningBulanPokok;
  double realAwalTebasHa;
  int realAwalPruningPokok;

  AddonTargetBlok({
    required this.blok,
    this.sph = 136,
    this.luasHa = 0,
    this.jumlahPokok = 0,
    this.rekomendasiPupukKg = 0,
    this.targetTebasBulanHa = 0,
    this.targetPruningBulanPokok = 0,
    this.realAwalTebasHa = 0,
    this.realAwalPruningPokok = 0,
  });

  Map<String, dynamic> toMap() => {
        'blok': blok,
        'sph': sph,
        'luasHa': luasHa,
        'jumlahPokok': jumlahPokok,
        'rekomendasiPupukKg': rekomendasiPupukKg,
        'targetTebasBulanHa': targetTebasBulanHa,
        'targetPruningBulanPokok': targetPruningBulanPokok,
        'realAwalTebasHa': realAwalTebasHa,
        'realAwalPruningPokok': realAwalPruningPokok,
      };

  factory AddonTargetBlok.fromMap(Map<String, dynamic> m) => AddonTargetBlok(
        blok: (m['blok'] ?? '').toString(),
        sph: int.tryParse((m['sph'] ?? 136).toString()) ?? 136,
        luasHa: double.tryParse((m['luasHa'] ?? 0).toString()) ?? 0,
        jumlahPokok: int.tryParse((m['jumlahPokok'] ?? 0).toString()) ?? 0,
        rekomendasiPupukKg: double.tryParse((m['rekomendasiPupukKg'] ?? 0).toString()) ?? 0,
        targetTebasBulanHa: double.tryParse((m['targetTebasBulanHa'] ?? 0).toString()) ?? 0,
        targetPruningBulanPokok: int.tryParse((m['targetPruningBulanPokok'] ?? 0).toString()) ?? 0,
        realAwalTebasHa: double.tryParse((m['realAwalTebasHa'] ?? 0).toString()) ?? 0,
        realAwalPruningPokok: int.tryParse((m['realAwalPruningPokok'] ?? 0).toString()) ?? 0,
      );
}

class AddonPekerjaanLog {
  String id;
  String tanggal; // yyyy-MM-dd
  String kopAfdeling;
  String jenisPekerjaan; // Chemis Gawangan, CPT, Oles Anak Kayu, Pemupukan
  String blok;
  double realHiHa;

  // Pupuk
  String jenisPupuk;
  int sph;
  double luasHa;
  int pokok;
  double rekomendasiPupukKg;
  double realPupukHa;
  int realPupukPokok;
  double realPupukKg;

  // Crash program HI
  double tebasHiHa;
  int pruningHiPokok;

  AddonPekerjaanLog({
    required this.id,
    required this.tanggal,
    required this.kopAfdeling,
    required this.jenisPekerjaan,
    required this.blok,
    required this.realHiHa,
    this.jenisPupuk = '-',
    this.sph = 136,
    this.luasHa = 0,
    this.pokok = 0,
    this.rekomendasiPupukKg = 0,
    this.realPupukHa = 0,
    this.realPupukPokok = 0,
    this.realPupukKg = 0,
    this.tebasHiHa = 0,
    this.pruningHiPokok = 0,
  });

  bool get pakaiMaterialChemis =>
      jenisPekerjaan == 'Chemis Gawangan' ||
      jenisPekerjaan == 'CPT' ||
      jenisPekerjaan == 'Oles Anak Kayu';

  Map<String, double> hitungMaterialDariHa(double ha) {
    final double f = pakaiMaterialChemis ? ha : 0.0;
    return {
      'Paraquat (0,5 Ltr/Ha)': f * 0.5,
      'Glifosat (0,6 Ltr/Ha)': f * 0.6,
      'Metil M. (0,03 kg/Ha)': f * 0.03,
      'Starlon (0,1 Ltr/Ha)': f * 0.1,
      'Solar (1,9 Ltr/Ha)': f * 1.9,
    };
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'tanggal': tanggal,
        'kopAfdeling': kopAfdeling,
        'jenisPekerjaan': jenisPekerjaan,
        'blok': blok,
        'realHiHa': realHiHa,
        'jenisPupuk': jenisPupuk,
        'sph': sph,
        'luasHa': luasHa,
        'pokok': pokok,
        'rekomendasiPupukKg': rekomendasiPupukKg,
        'realPupukHa': realPupukHa,
        'realPupukPokok': realPupukPokok,
        'realPupukKg': realPupukKg,
        'tebasHiHa': tebasHiHa,
        'pruningHiPokok': pruningHiPokok,
      };

  factory AddonPekerjaanLog.fromMap(Map<String, dynamic> m) => AddonPekerjaanLog(
        id: (m['id'] ?? '').toString(),
        tanggal: (m['tanggal'] ?? '').toString(),
        kopAfdeling: (m['kopAfdeling'] ?? '').toString(),
        jenisPekerjaan: (m['jenisPekerjaan'] ?? 'Chemis Gawangan').toString(),
        blok: (m['blok'] ?? '').toString(),
        realHiHa: double.tryParse((m['realHiHa'] ?? 0).toString()) ?? 0,
        jenisPupuk: (m['jenisPupuk'] ?? '-').toString(),
        sph: int.tryParse((m['sph'] ?? 136).toString()) ?? 136,
        luasHa: double.tryParse((m['luasHa'] ?? 0).toString()) ?? 0,
        pokok: int.tryParse((m['pokok'] ?? 0).toString()) ?? 0,
        rekomendasiPupukKg: double.tryParse((m['rekomendasiPupukKg'] ?? 0).toString()) ?? 0,
        realPupukHa: double.tryParse((m['realPupukHa'] ?? 0).toString()) ?? 0,
        realPupukPokok: int.tryParse((m['realPupukPokok'] ?? 0).toString()) ?? 0,
        realPupukKg: double.tryParse((m['realPupukKg'] ?? 0).toString()) ?? 0,
        tebasHiHa: double.tryParse((m['tebasHiHa'] ?? 0).toString()) ?? 0,
        pruningHiPokok: int.tryParse((m['pruningHiPokok'] ?? 0).toString()) ?? 0,
      );
}

String encodeAddonMaps(List<dynamic> list) => jsonEncode(list);
