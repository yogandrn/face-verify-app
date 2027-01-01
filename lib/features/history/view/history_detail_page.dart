import 'package:flutter/material.dart';

import '../../../cores/extensions/date_time_ext.dart';
import '../data/model/history_record.dart';
import 'widgets/history_widget.dart';

class HistoryDetailPage extends StatelessWidget {
  const HistoryDetailPage({super.key, required this.record});
  final HistoryRecord record;

  @override
  Widget build(BuildContext context) {
    final a = record.attendance;
    final text = Theme.of(context).textTheme;

    Widget timeCard(String label, DateTime? time) => Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Text(label),
              Text(time?.hourMinute ?? '-', style: text.headlineMedium),
            ],
          ),
        ),
      ),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Presensi')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(record.employee.name, style: text.headlineSmall),
          Text('${record.employee.employeeId} | ${a.date}'),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: UploadBadge(record.uploadStatus),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              timeCard('Masuk', a.checkIn),
              timeCard('Pulang', a.checkOut),
            ],
          ),
          const SizedBox(height: 16),
          const Text('Jam kerja', textAlign: TextAlign.center),
          Text(
            formatWork(a.workDuration),
            textAlign: TextAlign.center,
            style: text.displayMedium,
          ),
          const SizedBox(height: 16),
          ListTile(
            title: const Text('Telat'),
            trailing: Text(a.checkIn == null ? '-' : '${a.lateMinutes} menit'),
          ),
          ListTile(
            title: const Text('Pulang awal'),
            trailing: Text(
              a.checkOut == null ? '-' : '${a.earlyLeaveMinutes} menit',
            ),
          ),
        ],
      ),
    );
  }
}
