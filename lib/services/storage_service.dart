import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/ops_models.dart';
import 'cloud_sync_service.dart';

class StorageService {
  static const String _keyLaporan = 'kencana_ops_laporan_v2';
  static const String _keyKategori = 'kencana_ops_kategori_v2';
  static const String _keyKoperasi = 'kencana_ops_koperasi_v2';
  static const String _keyMandor = 'kencana_ops_mandor_v2';
  static const String _keyBlokMaster = 'kencana_ops_blok_master_v2';

  static Future<List<KategoriPekerjaanConfig>> getKategoriList() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyKategori);
    if (raw == null) {
      final defaults = [
        KategoriPekerjaanConfig(
          id: 'lhp_restan_gabungan',
          nama: 'LHP & Restan (Lengkap Jjg & Kg)',
          template: JenisTemplate.lhpRestanGabungan,
          defaultSatuan: 'jjg',
        ),
        KategoriPekerjaanConfig(
          id: 'lhp_panen',
          nama: 'LHP Panen',
          template: JenisTemplate.lhpPanen,
          defaultSatuan: 'jjg',
        ),
        KategoriPekerjaanConfig(
          id: 'restan_panen',
          nama: 'Restan & Panen',
          template: JenisTemplate.restanPanen,
          defaultSatuan: 'jjg',
        ),
        KategoriPekerjaanConfig(
          id: 'panen',
          nama: 'Panen',
          template: JenisTemplate.panenDual,
          defaultSatuan: 'Ha',
          defaultSubItems: ['Luasan (Ha)', 'Tonase (Ton)'],
        ),
        KategoriPekerjaanConfig(
          id: 'pemupukan',
          nama: 'Pemupukan',
          template: JenisTemplate.singleTarget,
          defaultSatuan: 'Ha',
        ),
        KategoriPekerjaanConfig(
          id: 'chemis',
          nama: 'Chemis',
          template: JenisTemplate.multiSubTarget,
          defaultSatuan: 'Ha',
          defaultSubItems: ['Chemis Gawangan', 'Chemis Piringan'],
        ),
      ];
      await saveKategoriList(defaults);
      return defaults;
    }
    final List decoded = json.decode(raw);
    return decoded.map((e) => KategoriPekerjaanConfig.fromMap(e)).toList();
  }

  static Future<void> saveKategoriList(
      List<KategoriPekerjaanConfig> list) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _keyKategori, json.encode(list.map((e) => e.toMap()).toList()));
  }

  static Future<List<String>> getKoperasiList() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_keyKoperasi) ??
        ['KOP. BSP', 'KOP. MSM', 'PLASMA AREA 4'];
  }

  static Future<void> saveKoperasiList(List<String> list) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_keyKoperasi, list);
  }

  static Future<List<String>> getMandorList() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_keyMandor) ??
        ['Mas Budi', 'Meti', 'Bambang', 'Pak Candra', 'Pak Ramin', 'Bang Edi'];
  }

  static Future<void> saveMandorList(List<String> list) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_keyMandor, list);
  }

  static Future<List<BlokMasterConfig>> getBlokMasterList() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyBlokMaster);
    if (raw == null) {
      final defaults = [
        BlokMasterConfig(kodeBlok: 'E.10', bjr: 9.5),
        BlokMasterConfig(kodeBlok: 'E.11', bjr: 9.8),
        BlokMasterConfig(kodeBlok: 'F.10', bjr: 10.2),
        BlokMasterConfig(kodeBlok: 'F.11', bjr: 10.0),
      ];
      await saveBlokMasterList(defaults);
      return defaults;
    }
    final List decoded = json.decode(raw);
    return decoded.map((e) => BlokMasterConfig.fromMap(e)).toList();
  }

  static Future<void> saveBlokMasterList(List<BlokMasterConfig> list) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _keyBlokMaster, json.encode(list.map((e) => e.toMap()).toList()));
  }

  static Future<List<RealisasiLaporan>> getLaporanList() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyLaporan);
    if (raw == null) return [];
    final List decoded = json.decode(raw);
    final list = decoded.map((e) => RealisasiLaporan.fromMap(e)).toList();
    list.sort((a, b) => b.tanggal.compareTo(a.tanggal));
    return list;
  }

  static Future<void> saveLaporan(RealisasiLaporan laporan) async {
    final user = await CloudSyncService.getDeviceUserName();
    laporan.updatedBy = user;
    laporan.updatedAtIso = DateTime.now().toIso8601String();

    final list = await getLaporanList();
    final idx = list.indexWhere((e) => e.id == laporan.id);
    if (idx >= 0) {
      list[idx] = laporan;
    } else {
      list.insert(0, laporan);
    }
    await replaceAllLaporan(list);
    CloudSyncService.pushLaporanToCloud(laporan);
  }

  static Future<void> replaceAllLaporan(List<RealisasiLaporan> list) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _keyLaporan,
      json.encode(list.map((e) => e.toMap()).toList()),
    );
  }

  static Future<void> deleteLaporan(String id) async {
    final list = await getLaporanList();
    list.removeWhere((e) => e.id == id);
    await replaceAllLaporan(list);
    CloudSyncService.deleteLaporanFromCloud(id);
  }
}
