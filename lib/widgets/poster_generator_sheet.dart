  Widget _buildRestanPosterBody(RealisasiLaporan lap) {
    final r = lap.restanData ?? RestanData();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _statChip('Restan Kmrn',
                  '${r.restanKmrnJjg} Jjg (${WaFormatterService.fmtNum(r.restanKmrnKg)} kg)'),
              _statChip('Panen HI',
                  '${r.panenHiJjg} Jjg (${WaFormatterService.fmtNum(r.panenHiKg)} kg)'),
              _statChip('Kirim HI',
                  '${r.totalKirimJjg} Jjg (${WaFormatterService.fmtNum(r.totalKirimKg)} kg)'),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFDCFCE7),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'RESTAN HI: ${r.restanHiJjg} Jjg (${WaFormatterService.fmtNum(r.restanHiKg)} kg) • Brondol: ${WaFormatterService.fmtNum(r.brondolKg)} kg',
              style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  color: Color(0xFF14532D)),
            ),
          ),

          // RINCIAN BLOK KIRIM HI
          const Divider(height: 16),
          Text(
              'Rincian Kirim HI (${r.totalKirimJjg} jjg / ${WaFormatterService.fmtNum(r.totalKirimKg)} kg):',
              style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  color: Color(0xFF1B5E20))),
          const SizedBox(height: 4),
          if (r.kirimList.isEmpty)
            const Text('• Tidak ada pengiriman (0 jjg)',
                style: TextStyle(fontSize: 12, color: Colors.black54))
          else
            ...r.kirimList.map((k) => Text(
                  '• Blok ${k.blok} = ${k.jjg} jjg (est ${WaFormatterService.fmtNum(k.kg)} kg)',
                  style: const TextStyle(fontSize: 12),
                )),

          // RINCIAN BLOK RESTAN TPH
          const Divider(height: 16),
          const Text('Rincian Blok Restan TPH:',
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  color: Color(0xFF1B5E20))),
          const SizedBox(height: 4),
          if (r.blokRestanList.isEmpty)
            const Text('• Nihil (0 jjg)',
                style: TextStyle(fontSize: 12, color: Colors.black54))
          else
            ...r.blokRestanList.map((b) => Text(
                  '• ${b.blok} = ${b.jjg} jjg (${WaFormatterService.fmtNum(b.kg)} kg)',
                  style: const TextStyle(fontSize: 12),
                )),

          // RINCIAN BLOK RESTAN TERMINAL
          const Divider(height: 16),
          Text('Rincian Blok Restan Terminal = ${r.totalTerminalJjg} jjg:',
              style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  color: Color(0xFF1B5E20))),
          const SizedBox(height: 4),
          if (r.terminalRestanList.isEmpty)
            const Text('• Nihil (0 jjg)',
                style: TextStyle(fontSize: 12, color: Colors.black54))
          else
            ...r.terminalRestanList.map((t) => Text(
                  '• ${t.blok} = ${t.jjg} jjg${t.kg > 0 ? ' (${WaFormatterService.fmtNum(t.kg)} kg)' : ''}',
                  style: const TextStyle(fontSize: 12),
                )),
        ],
      ),
    );
  }
