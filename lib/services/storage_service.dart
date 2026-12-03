import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/ops_models.dart';

class StorageService {
  static const String _keyLaporan = 'kencana_ops_laporan_v2';
  static const String _keyMandor = 'kencana_ops_mandor_v2';
  static const String _keyKoperasi = 'kencana_ops_koperasi_v2';
  static const String _keyKategori = 'kencana_ops_kategori_v3';
  static const String _keyBlok = 'kencana_ops_blok_v1';
  static const String _keyPemanen = 'kencana_ops_pemanen_v1';

  static Future<List<RealisasiLaporan>> getLaporanList() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_keyLaporan) ?? [];
    final list = raw.map((e) => RealisasiLaporan.fromJson(e)).toList();
    list.sort((a, b) => b.tanggal.compareTo(a.tanggal));
    return list;
  }

  static Future<RealisasiLaporan?> getLatestLaporan({
    required String kategoriId,
    required String koperasi,
    required String mandor,
  }) async {
    final list = await getLaporanList();
    try {
      return list.firstWhere(
        (e) =>
            e.kategoriId == kategoriId &&
            e.koperasi == koperasi &&
            e.mandor == mandor,
      );
    } catch (_) {
      try {
        return list.firstWhere((e) => e.kategoriId == kategoriId);
      } catch (_) {
        return null;
      }
    }
  }

  static Future<RealisasiLaporan?> getLatestLhpByKoperasi(
      String koperasi) async {
    final list = await getLaporanList();
    try {
      return list.firstWhere(
        (e) =>
            e.jenisTemplate == JenisTemplate.lhpPanen && e.koperasi == koperasi,
      );
    } catch (_) {
      return null;
    }
  }

  static Future<RealisasiLaporan?> getLatestRestanByKoperasi(
      String koperasi) async {
    final list = await getLaporanList();
    try {
      return list.firstWhere(
        (e) =>
            e.jenisTemplate == JenisTemplate.restanPanen &&
            e.koperasi == koperasi,
      );
    } catch (_) {
      return null;
    }
  }

  static Future<void> saveLaporan(RealisasiLaporan item) async {
    final prefs = await SharedPreferences.getInstance();
    final list = await getLaporanList();
    final idx = list.indexWhere((e) => e.id == item.id);
    if (idx >= 0) {
      list[idx] = item;
    } else {
      list.insert(0, item);
    }
    await prefs.setStringList(
        _keyLaporan, list.map((e) => e.toJson()).toList());
  }

  static Future<void> deleteLaporan(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final list = await getLaporanList();
    list.removeWhere((e) => e.id == id);
    await prefs.setStringList(
        _keyLaporan, list.map((e) => e.toJson()).toList());
  }

  // --- MASTER BLOK ---
  static Future<List<String>> getBlokList() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_keyBlok) ??
        [
          'E006A',
          'E007A',
          'E009A',
          'E0018A',
          'E.0010A',
          'E.0011A',
          'E.0012A',
          'E.0013',
          'E.0015',
          'E002',
          'E005',
          'E006b',
        ];
  }

  static Future<void> saveBlokList(List<String> list) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_keyBlok, list);
  }

  // --- MASTER PEMANEN ---
  static Future<List<String>> getPemanenList() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_keyPemanen) ??
        [
          'Arnoldus',
          'Wihelmus',
          'Amir',
          'Hamid P',
          'Yulianus',
          'Kamilus',
          'Evipanus',
          'Sebastian',
          'Simon',
          'Yunus',
        ];
  }

  static Future<void> savePemanenList(List<String> list) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_keyPemanen, list);
  }

  // --- MASTER MANDOR ---
  static Future<List<String>> getMandorList() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_keyMandor) ??
        [
          'Albar mooduto',
          'Edy Jainal',
          'Abd Rahman H',
          'Meti',
          'Mas Budi',
        ];
  }

  static Future<void> saveMandorList(List<String> list) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_keyMandor, list);
  }

  // --- MASTER KOPERASI ---
  static Future<List<String>> getKoperasiList() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_keyKoperasi) ??
        [
          'KOP. BSP',
          'KOP. MSM',
          'PLASMA AREA 4',
        ];
  }

  static Future<void> saveKoperasiList(List<String> list) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_keyKoperasi, list);
  }

  // --- MASTER KATEGORI PEKERJAAN ---
  static Future<List<KategoriPekerjaanConfig>> getKategoriList() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_keyKategori);
    if (raw != null && raw.isNotEmpty) {
      return raw
          .map((e) => KategoriPekerjaanConfig.fromMap(json.decode(e)))
          .toList();
    }
    return [
      KategoriPekerjaanConfig(
        id: 'panen',
        nama: 'PANEN',
        template: JenisTemplate.panenDual,
        defaultSatuan: 'Ha',
        defaultSubItems: ['HA PANEN', 'TONASE PANEN'],
      ),
      KategoriPekerjaanConfig(
        id: 'lhp_panen',
        nama: 'Laporan Harian Panen (LHP)',
        template: JenisTemplate.lhpPanen,
        defaultSatuan: 'Jjg',
      ),
      KategoriPekerjaanConfig(
        id: 'restan_panen',
        nama: 'Restan dan Panen',
        template: JenisTemplate.restanPanen,
        defaultSatuan: 'Jjg',
      ),
      KategoriPekerjaanConfig(
        id: 'pemupukan',
        nama: 'Pemupukan NPK 13',
        template: JenisTemplate.singleTarget,
        defaultSatuan: 'kg',
        defaultSubItems: ['Pemupukan NPK 13'],
      ),
      KategoriPekerjaanConfig(
        id: 'chemis',
        nama: 'Chemis',
        template: JenisTemplate.multiSubTarget,
        defaultSatuan: 'Ha',
        defaultSubItems: ['Semprot Gawangan', 'Semprot CPT'],
      ),
      KategoriPekerjaanConfig(
        id: 'rawat_manual',
        nama: 'Tebas / Pruning Manual',
        template: JenisTemplate.singleTarget,
        defaultSatuan: 'Ha',
        defaultSubItems: ['Tebas Gawangan'],
      ),
    ];
  }

  static Future<void> saveKategoriList(
      List<KategoriPekerjaanConfig> list) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
        _keyKategori, list.map((e) => json.encode(e.toMap())).toList());
  }

  // --- EXPORT / IMPORT MASTER DATA VIA WHATSAPP ---
  static Future<String> exportMasterJson() async {
    final data = {
      'blok': await getBlokList(),
      'pemanen': await getPemanenList(),
      'mandor': await getMandorList(),
      'koperasi': await getKoperasiList(),
      'kategori': (await getKategoriList()).map((e) => e.toMap()).toList(),
    };
    return 'KENCANA_MASTER:${json.encode(data)}';
  }

  static Future<bool> importMasterJson(String rawText) async {
    try {
      final clean = rawText.trim().replaceFirst('KENCANA_MASTER:', '');
      final map = json.decode(clean) as Map<String, dynamic>;
      if (map['blok'] != null) {
        await saveBlokList(List<String>.from(map['blok']));
      }
      if (map['pemanen'] != null) {
        await savePemanenList(List<String>.from(map['pemanen']));
      }
      if (map['mandor'] != null) {
        await saveMandorList(List<String>.from(map['mandor']));
      }
      if (map['koperasi'] != null) {
        await saveKoperasiList(List<String>.from(map['koperasi']));
      }
      if (map['kategori'] != null) {
        final kats = (map['kategori'] as List)
            .map((e) => KategoriPekerjaanConfig.fromMap(e))
            .toList();
        await saveKategoriList(kats);
      }
      return true;
    } catch (_) {
      return false;
    }
  }
}
