import 'dart:convert';

enum JenisTemplate {
  panenDual,      // Format 1: Dual Target (Ha Panen + Tonase Panen, BJR, Jjg)
  singleTarget,   // Format 2: Single Target (Pemupukan NPK 13, Pruning, Tebas)
  multiSubTarget, // Format 3: Multi-Sub dalam 1 laporan (Chemis Gawangan + CPT)
}

class SubRealisasiItem {
  String subJudul;
  String periodeLabel;
  String ketHari;
  double targetBulan;
  double hariKerjaEfektif;
  double targetPerHari;
  double targetShi;
  double actualHi;
  double actualShi;
  double sisaHari;
  String satuan;
  double? bjr;
  int? jjgHi;
  int? jjgShi;

  SubRealisasiItem({
    required this.subJudul,
    this.periodeLabel = 'Des',
    this.ketHari = '',
    required this.targetBulan,
    required this.hariKerjaEfektif,
    required this.targetPerHari,
    required this.targetShi,
    required this.actualHi,
    required this.actualShi,
    required this.sisaHari,
    required this.satuan,
    this.bjr,
    this.jjgHi,
    this.jjgShi,
  });

  double get achievement =>
      targetBulan > 0 ? (actualShi / targetBulan) * 100 : 0;

  double get sisaTarget =>
      (targetBulan - actualShi) < 0 ? 0 : (targetBulan - actualShi);

  double get targetActualPerHari =>
      sisaHari > 0 ? (sisaTarget / sisaHari) : 0;

  Map<String, dynamic> toMap() => {
        'subJudul': subJudul,
        'periodeLabel': periodeLabel,
        'ketHari': ketHari,
        'targetBulan': targetBulan,
        'hariKerjaEfektif': hariKerjaEfektif,
        'targetPerHari': targetPerHari,
        'targetShi': targetShi,
        'actualHi': actualHi,
        'actualShi': actualShi,
        'sisaHari': sisaHari,
        'satuan': satuan,
        'bjr': bjr,
        'jjgHi': jjgHi,
        'jjgShi': jjgShi,
      };

  factory SubRealisasiItem.fromMap(Map<String, dynamic> map) => SubRealisasiItem(
        subJudul: map['subJudul'] ?? '',
        periodeLabel: map['periodeLabel'] ?? 'Des',
        ketHari: map['ketHari'] ?? '',
        targetBulan: (map['targetBulan'] ?? 0).toDouble(),
        hariKerjaEfektif: (map['hariKerjaEfektif'] ?? 1).toDouble(),
        targetPerHari: (map['targetPerHari'] ?? 0).toDouble(),
        targetShi: (map['targetShi'] ?? 0).toDouble(),
        actualHi: (map['actualHi'] ?? 0).toDouble(),
        actualShi: (map['actualShi'] ?? 0).toDouble(),
        sisaHari: (map['sisaHari'] ?? 0).toDouble(),
        satuan: map['satuan'] ?? 'Ha',
        bjr: map['bjr'] != null ? (map['bjr']).toDouble() : null,
        jjgHi: map['jjgHi'],
        jjgShi: map['jjgShi'],
      );
}

class RealisasiLaporan {
  String id;
  DateTime tanggal;
  String koperasi;
  String mandor;
  String kategoriId;
  String namaAktivitas;
  JenisTemplate jenisTemplate;
  List<SubRealisasiItem> items;
  String catatan;

  RealisasiLaporan({
    required this.id,
    required this.tanggal,
    required this.koperasi,
    required this.mandor,
    required this.kategoriId,
    required this.namaAktivitas,
    required this.jenisTemplate,
    required this.items,
    this.catatan = '',
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'tanggal': tanggal.toIso8601String(),
        'koperasi': koperasi,
        'mandor': mandor,
        'kategoriId': kategoriId,
        'namaAktivitas': namaAktivitas,
        'jenisTemplate': jenisTemplate.index,
        'items': items.map((x) => x.toMap()).toList(),
        'catatan': catatan,
      };

  factory RealisasiLaporan.fromMap(Map<String, dynamic> map) => RealisasiLaporan(
        id: map['id'],
        tanggal: DateTime.parse(map['tanggal']),
        koperasi: map['koperasi'] ?? 'KOP. BSP',
        mandor: map['mandor'] ?? '',
        kategoriId: map['kategoriId'] ?? 'custom',
        namaAktivitas: map['namaAktivitas'] ?? '',
        jenisTemplate: JenisTemplate.values[map['jenisTemplate'] ?? 1],
        items: List<SubRealisasiItem>.from(
            (map['items'] ?? []).map((x) => SubRealisasiItem.fromMap(x))),
        catatan: map['catatan'] ?? '',
      );

  String toJson() => json.encode(toMap());
  factory RealisasiLaporan.fromJson(String source) =>
      RealisasiLaporan.fromMap(json.decode(source));
}

class KategoriPekerjaanConfig {
  String id;
  String nama;
  JenisTemplate template;
  String defaultSatuan;
  List<String> defaultSubItems;

  KategoriPekerjaanConfig({
    required this.id,
    required this.nama,
    required this.template,
    required this.defaultSatuan,
    this.defaultSubItems = const [],
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'nama': nama,
        'template': template.index,
        'defaultSatuan': defaultSatuan,
        'defaultSubItems': defaultSubItems,
      };

  factory KategoriPekerjaanConfig.fromMap(Map<String, dynamic> map) =>
      KategoriPekerjaanConfig(
        id: map['id'],
        nama: map['nama'],
        template: JenisTemplate.values[map['template'] ?? 1],
        defaultSatuan: map['defaultSatuan'] ?? 'Ha',
        defaultSubItems: List<String>.from(map['defaultSubItems'] ?? []),
      );
}
