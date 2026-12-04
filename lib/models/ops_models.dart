import 'dart:convert';

enum JenisTemplate {
  panenDual,
  singleTarget,
  multiSubTarget,
  lhpPanen,
  restanPanen,
  lhpRestanGabungan, // Format ke-6: LHP + Restan Blok & Terminal (Jjg & Kg lengkap)
}

class PemanenLhpItem {
  String nama;
  int jjg;
  double ha;
  double brndl;

  PemanenLhpItem({
    required this.nama,
    required this.jjg,
    required this.ha,
    required this.brndl,
  });

  Map<String, dynamic> toMap() => {
        'nama': nama,
        'jjg': jjg,
        'ha': ha,
        'brndl': brndl,
      };

  factory PemanenLhpItem.fromMap(Map<String, dynamic> map) => PemanenLhpItem(
        nama: map['nama'] ?? '',
        jjg: map['jjg'] ?? 0,
        ha: (map['ha'] ?? 0).toDouble(),
        brndl: (map['brndl'] ?? 0).toDouble(),
      );
}

class BlokLhpItem {
  String kodeBlok;
  bool isScoutHarvesting;
  List<PemanenLhpItem> pemanenList;

  BlokLhpItem({
    required this.kodeBlok,
    this.isScoutHarvesting = false,
    required this.pemanenList,
  });

  int get totalJjg => pemanenList.fold(0, (sum, e) => sum + e.jjg);
  int get totalHk => pemanenList.length;
  double get totalHa => pemanenList.fold(0.0, (sum, e) => sum + e.ha);
  double get totalBrndl => pemanenList.fold(0.0, (sum, e) => sum + e.brndl);

  Map<String, dynamic> toMap() => {
        'kodeBlok': kodeBlok,
        'isScoutHarvesting': isScoutHarvesting,
        'pemanenList': pemanenList.map((e) => e.toMap()).toList(),
      };

  factory BlokLhpItem.fromMap(Map<String, dynamic> map) => BlokLhpItem(
        kodeBlok: map['kodeBlok'] ?? '',
        isScoutHarvesting: map['isScoutHarvesting'] ?? false,
        pemanenList: List<PemanenLhpItem>.from(
            (map['pemanenList'] ?? []).map((x) => PemanenLhpItem.fromMap(x))),
      );
}

class RestanBlokEntry {
  String blok;
  int jjg;
  double kg;

  RestanBlokEntry({
    required this.blok,
    required this.jjg,
    this.kg = 0,
  });

  Map<String, dynamic> toMap() => {'blok': blok, 'jjg': jjg, 'kg': kg};

  factory RestanBlokEntry.fromMap(Map<String, dynamic> map) => RestanBlokEntry(
        blok: map['blok'] ?? '',
        jjg: map['jjg'] ?? 0,
        kg: (map['kg'] ?? 0).toDouble(),
      );
}

class RestanData {
  int restanKmrnJjg;
  double restanKmrnKg;
  int panenHiJjg;
  double panenHiKg;
  double brondolKg;
  List<RestanBlokEntry> panenPerBlokList;
  List<RestanBlokEntry> kirimList;
  List<RestanBlokEntry> blokRestanList;
  List<RestanBlokEntry> terminalRestanList;

  RestanData({
    this.restanKmrnJjg = 0,
    this.restanKmrnKg = 0,
    this.panenHiJjg = 0,
    this.panenHiKg = 0,
    this.brondolKg = 0,
    this.panenPerBlokList = const [],
    this.kirimList = const [],
    this.blokRestanList = const [],
    this.terminalRestanList = const [],
  });

  int get totalKirimJjg => kirimList.fold(0, (s, e) => s + e.jjg);
  double get totalKirimKg => kirimList.fold(0.0, (s, e) => s + e.kg);

  int get totalBlokRestanJjg => blokRestanList.fold(0, (s, e) => s + e.jjg);
  double get totalBlokRestanKg => blokRestanList.fold(0.0, (s, e) => s + e.kg);

  int get totalTerminalJjg => terminalRestanList.fold(0, (s, e) => s + e.jjg);
  double get totalTerminalKg =>
      terminalRestanList.fold(0.0, (s, e) => s + e.kg);

  int get restanHiJjg => totalBlokRestanJjg + totalTerminalJjg;
  double get restanHiKg => totalBlokRestanKg + totalTerminalKg;

  Map<String, dynamic> toMap() => {
        'restanKmrnJjg': restanKmrnJjg,
        'restanKmrnKg': restanKmrnKg,
        'panenHiJjg': panenHiJjg,
        'panenHiKg': panenHiKg,
        'brondolKg': brondolKg,
        'panenPerBlokList': panenPerBlokList.map((e) => e.toMap()).toList(),
        'kirimList': kirimList.map((e) => e.toMap()).toList(),
        'blokRestanList': blokRestanList.map((e) => e.toMap()).toList(),
        'terminalRestanList':
            terminalRestanList.map((e) => e.toMap()).toList(),
      };

  factory RestanData.fromMap(Map<String, dynamic> map) => RestanData(
        restanKmrnJjg: map['restanKmrnJjg'] ?? 0,
        restanKmrnKg: (map['restanKmrnKg'] ?? 0).toDouble(),
        panenHiJjg: map['panenHiJjg'] ?? 0,
        panenHiKg: (map['panenHiKg'] ?? 0).toDouble(),
        brondolKg: (map['brondolKg'] ?? 0).toDouble(),
        panenPerBlokList: List<RestanBlokEntry>.from(
            (map['panenPerBlokList'] ?? [])
                .map((x) => RestanBlokEntry.fromMap(x))),
        kirimList: List<RestanBlokEntry>.from(
            (map['kirimList'] ?? []).map((x) => RestanBlokEntry.fromMap(x))),
        blokRestanList: List<RestanBlokEntry>.from((map['blokRestanList'] ?? [])
            .map((x) => RestanBlokEntry.fromMap(x))),
        terminalRestanList: List<RestanBlokEntry>.from(
            (map['terminalRestanList'] ?? [])
                .map((x) => RestanBlokEntry.fromMap(x))),
      );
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
  List<BlokLhpItem> blokLhpList;
  RestanData? restanData;
  String catatan;
  bool isLockedByHost;
  String updatedBy;
  String updatedAtIso;

  RealisasiLaporan({
    required this.id,
    required this.tanggal,
    required this.koperasi,
    required this.mandor,
    required this.kategoriId,
    required this.namaAktivitas,
    required this.jenisTemplate,
    required this.items,
    this.blokLhpList = const [],
    this.restanData,
    this.catatan = '',
    this.isLockedByHost = false,
    this.updatedBy = 'User',
    String? updatedAtIso,
  }) : updatedAtIso = updatedAtIso ?? DateTime.now().toIso8601String();

  Map<String, dynamic> toMap() => {
        'id': id,
        'tanggal': tanggal.toIso8601String(),
        'koperasi': koperasi,
        'mandor': mandor,
        'kategoriId': kategoriId,
        'namaAktivitas': namaAktivitas,
        'jenisTemplate': jenisTemplate.index,
        'items': items.map((x) => x.toMap()).toList(),
        'blokLhpList': blokLhpList.map((x) => x.toMap()).toList(),
        'restanData': restanData?.toMap(),
        'catatan': catatan,
        'isLockedByHost': isLockedByHost,
        'updatedBy': updatedBy,
        'updatedAtIso': updatedAtIso,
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
        blokLhpList: List<BlokLhpItem>.from(
            (map['blokLhpList'] ?? []).map((x) => BlokLhpItem.fromMap(x))),
        restanData: map['restanData'] != null
            ? RestanData.fromMap(map['restanData'])
            : null,
        catatan: map['catatan'] ?? '',
        isLockedByHost: map['isLockedByHost'] ?? false,
        updatedBy: map['updatedBy'] ?? 'User',
        updatedAtIso:
            map['updatedAtIso'] ?? DateTime.now().toIso8601String(),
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

class BlokMasterConfig {
  String kodeBlok;
  double bjr;

  BlokMasterConfig({
    required this.kodeBlok,
    required this.bjr,
  });

  Map<String, dynamic> toMap() => {
        'kodeBlok': kodeBlok,
        'bjr': bjr,
      };

  factory BlokMasterConfig.fromMap(Map<String, dynamic> map) => BlokMasterConfig(
        kodeBlok: map['kodeBlok'] ?? '',
        bjr: (map['bjr'] ?? 9.0).toDouble(),
      );
}
