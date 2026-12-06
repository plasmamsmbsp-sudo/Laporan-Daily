import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'addon_models.dart';

class AddonStorage {
  static const _keyKem = 'addon_kemandoran_v2';
  static const _keyLogs = 'addon_pekerjaan_logs_v2';
  static const _keyTargets = 'addon_target_blok_v2';

  static Future<List<AddonKemandoran>> loadKemandoran() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyKem);
    if (raw == null || raw.isEmpty) {
      return [
        AddonKemandoran(
          id: 'kem_default',
          nama: 'Kemandoran Rawat 1',
          afdeling: 'Afdeling Plasma BSP',
          anggota: [
            AddonKaryawan(id: 'k_1', nama: 'Anggota 1', kategori: 'Hadir'),
          ],
        ),
      ];
    }
    final list = jsonDecode(raw) as List;
    return list
        .map((e) => AddonKemandoran.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  static Future<void> saveKemandoran(List<AddonKemandoran> data) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyKem, encodeAddonMaps(data.map((e) => e.toMap()).toList()));
  }

  static Future<List<AddonPekerjaanLog>> loadLogs() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyLogs);
    if (raw == null || raw.isEmpty) return [];
    final list = jsonDecode(raw) as List;
    return list
        .map((e) => AddonPekerjaanLog.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  static Future<void> saveLogs(List<AddonPekerjaanLog> data) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyLogs, encodeAddonMaps(data.map((e) => e.toMap()).toList()));
  }

  static Future<List<AddonTargetBlok>> loadTargets() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyTargets);
    if (raw == null || raw.isEmpty) {
      return [
        AddonTargetBlok(
          blok: 'BLOK A01',
          sph: 136,
          luasHa: 25.0,
          jumlahPokok: 3400,
          rekomendasiPupukKg: 1700,
          targetTebasBulanHa: 25.0,
          targetPruningBulanPokok: 3400,
        ),
        AddonTargetBlok(
          blok: 'BLOK A02',
          sph: 135,
          luasHa: 28.0,
          jumlahPokok: 3780,
          rekomendasiPupukKg: 1890,
          targetTebasBulanHa: 28.0,
          targetPruningBulanPokok: 3780,
        ),
      ];
    }
    final list = jsonDecode(raw) as List;
    return list
        .map((e) => AddonTargetBlok.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  static Future<void> saveTargets(List<AddonTargetBlok> data) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyTargets, encodeAddonMaps(data.map((e) => e.toMap()).toList()));
  }
}
