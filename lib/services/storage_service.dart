import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/ops_models.dart';

class StorageService {
  static const String _keyLaporan = 'kencana_ops_laporan_v2';
  static const String _keyMandor = 'kencana_ops_mandor_v2';
  static const String _keyKoperasi = 'kencana_ops_koperasi_v2';
  static const String _keyKategori = 'kencana_ops_kategori_v2';

  static Future<List<RealisasiLaporan>> getLaporanList() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_keyLaporan) ?? [];
    final list = raw.map((e) => RealisasiLaporan.fromJson(e)).toList();
    list.sort((a, b) => b.tanggal.compareTo(a.tanggal));
    return list;
  }

  // Ambil laporan terakhir berdasarkan kategori, koperasi, dan mandor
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
}
