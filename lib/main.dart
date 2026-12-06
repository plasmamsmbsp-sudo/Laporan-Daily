import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:permission_handler/permission_handler.dart';
import 'screens/home_screen.dart';
import 'rawat_addon/addon_absensi_screen.dart';
import 'rawat_addon/addon_pekerjaan_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID', null);

  // Minta izin notifikasi otomatis di Android 13+
  try {
    if (await Permission.notification.isDenied) {
      await Permission.notification.request();
    }
  } catch (_) {}

  runApp(const KencanaOpsApp());
}

class KencanaOpsApp extends StatelessWidget {
  const KencanaOpsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Kencana Ops Daily',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1B5E20),
          primary: const Color(0xFF1B5E20),
          secondary: const Color(0xFFFACC15),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF1B5E20),
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: Color(0xFF1B5E20),
          foregroundColor: Colors.white,
        ),
      ),
      home: const HomeScreen(),
    );
  }
}
Widget _bungkusDenganMenuAddon(BuildContext context, Widget child) {
  return Stack(
    children: [
      child,
      Positioned(
        right: 12,
        bottom: 16,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            FloatingActionButton.small(
              heroTag: 'btn_addon_absensi',
              backgroundColor: const Color(0xFF1B5E20),
              foregroundColor: Colors.white,
              tooltip: 'Master Absensi Kemandoran',
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const AddonAbsensiScreen()),
                );
              },
              child: const Icon(Icons.fact_check, size: 18),
            ),
            const SizedBox(height: 8),
            FloatingActionButton.extended(
              heroTag: 'btn_addon_rawat',
              backgroundColor: const Color(0xFFF9A825),
              foregroundColor: const Color(0xFF1B5E20),
              icon: const Icon(Icons.grass, size: 18),
              label: const Text(
                'Rawat & Material',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
              ),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const AddonPekerjaanScreen()),
                );
              },
            ),
          ],
        ),
      ),
    ],
  );
}
