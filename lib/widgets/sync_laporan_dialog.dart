import 'package:flutter/material.dart';
import '../models/ops_models.dart';
import '../services/share_sync_service.dart';

class SyncLaporanDialog {
  /// Dialog pilihan cara kirim laporan ke HP lain
  static void showShareOptions(
    BuildContext context, {
    required List<RealisasiLaporan> targetList,
    String title = 'Kirim Data Realisasi ke HP Lain',
  }) {
    if (targetList.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Belum ada data realisasi untuk dikirim')),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 6),
            Text(
              'Total ${targetList.length} laporan siap ditransfer ke HP kerani / mandor / asisten.',
              style: const TextStyle(fontSize: 12, color: Colors.black54),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFFDCFCE7),
                child: Icon(Icons.insert_drive_file, color: Color(0xFF15803D)),
              ),
              title: const Text('Kirim via File Backup WA (.json)',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: const Text(
                  'Direkomendasikan — anti terpotong untuk data banyak'),
              onTap: () async {
                Navigator.pop(ctx);
                await ShareSyncService.shareLaporanAsFile(targetList);
              },
            ),
            if (targetList.length == 1)
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFFEF9C3),
                  child: Icon(Icons.chat, color: Color(0xFFA16207)),
                ),
                title: const Text('Kirim via Kode Pesan WA',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: const Text(
                    'Kirim langsung sebagai teks chat untuk disalin penerima'),
                onTap: () async {
                  Navigator.pop(ctx);
                  await ShareSyncService.shareSingleAsText(targetList.first);
                },
              ),
          ],
        ),
      ),
    );
  }

  /// Dialog Import Data dari HP Lain
  static void showImportDialog(
    BuildContext context, {
    required VoidCallback onImported,
  }) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Import Data dari HP Lain'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Tempel pesan kode KENCANA_LAPORAN:... atau isi file .json yang dikirim dari HP lain:',
              style: TextStyle(fontSize: 12, color: Colors.black54),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: ctrl,
              maxLines: 5,
              decoration: const InputDecoration(
                hintText: 'Tempel di sini...',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton.icon(
            onPressed: () async {
              final count =
                  await ShareSyncService.importFromRawContent(ctrl.text);
              if (ctx.mounted) {
                Navigator.pop(ctx);
                if (count >= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                          'Berhasil memuat $count data realisasi dari HP lain!'),
                      backgroundColor: const Color(0xFF15803D),
                    ),
                  );
                  onImported();
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                          'Format data tidak terbaca. Pastikan menyalin seluruh pesan/isi file.'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            icon: const Icon(Icons.download_done),
            label: const Text('Import Data'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1B5E20),
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
