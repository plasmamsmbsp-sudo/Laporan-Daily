import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'rawat_models.dart';

class RawatStorage {
  static const _kKemandoran = 'rawat_kemandoran_v1';
  static const _kLogs = 'rawat_logs_v1';
  static const _kBlokTarget = 'rawat_blok_target_v1';

  static Future<List<KemandoranAbsensi>> loadKemandoran() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_kKemandoran);
    if (raw == null || raw.isEmpty) {
      return [
        KemandoranAbsensi(
          id: 'kem_1',
          namaKemandoran: 'Kemandoran Rawat 1',
          afdeling: 'Afdeling Plasma BSP',
          anggota: [
            AbsensiKaryawan(id: 'a1', nama: 'Anggota 1', kategori: 'Hadir'),
          ],
        ),
      ];
    }
    return (jsonDecode(raw) as List).map((e) => KemandoranAbsensi.fromJson(e)).toList();
  }

  static Future<void> saveKemandoran(List<KemandoranAbsensi> data) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_kKemandoran, encodeRawatList(data));
  }

  static Future<List<LogPekerjaanRawat>> loadLogs() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_kLogs);
    if (raw == null || raw.isEmpty) return [];
    return (jsonDecode(raw) as List).map((e) => LogPekerjaanRawat.fromJson(e)).toList();
  }

  static Future<void> saveLogs(List<LogPekerjaanRawat> data) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_kLogs, encodeRawatList(data));
  }

  static Future<List<BlokTargetRawat>> loadBlokTargets() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_kBlokTarget);
    if (raw == null || raw.isEmpty) {
      return [
        BlokTargetRawat(
          blok: 'BLOK A01',
          luasHa: 25.0,
          sph: 136,
          jumlahPokok: 3400,
          targetTebasHa: 25.0,
          targetPruningPokok: 3400,
          rekomendasiPupukKg: 1700,
        ),
        BlokTargetRawat(
          blok: 'BLOK A02',
          luasHa: 28.0,
          sph: 135,
          jumlahPokok: 3780,
          targetTebasHa: 28.0,
          targetPruningPokok: 3780,
          rekomendasiPupukKg: 1890,
        ),
      ];
    }
    return (jsonDecode(raw) as List).map((e) => BlokTargetRawat.fromJson(e)).toList();
  }

  static Future<void> saveBlokTargets(List<BlokTargetRawat> data) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_kBlokTarget, encodeRawatList(data));
  }
}
