import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../cores/extensions/date_time_ext.dart';
import '../../../cores/route/app_routes.dart';
import '../../../cores/widgets/app_alert.dart';
import '../provider/history_provider.dart';
import 'widgets/history_widget.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});
  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  HistoryProvider get _provider => context.read<HistoryProvider>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _run(_provider.load));
  }

  Future<void> _run(Future<void> Function() action) async {
    final provider = _provider;
    await action();
    final error = provider.error;
    if (mounted && error != null) {
      AppAlert.show(context, error, type: AlertType.error);
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _provider.date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null && mounted) {
      await _run(() => _provider.setDate(picked));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<HistoryProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('History')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          OutlinedButton.icon(
            onPressed: _pickDate,
            icon: const Icon(Icons.calendar_today),
            label: Text(state.date.dateKey),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<int?>(
            initialValue: state.employeeId,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Karyawan'),
            items: [
              const DropdownMenuItem(
                value: null,
                child: Text('Semua karyawan'),
              ),
              for (final e in state.employees)
                DropdownMenuItem(value: e.id, child: Text(e.name)),
            ],
            onChanged: (id) => _run(() => _provider.setEmployee(id)),
          ),
          const SizedBox(height: 12),
          if (state.loading)
            const Center(child: CircularProgressIndicator())
          else if (state.error != null)
            Center(
              child: TextButton(
                onPressed: () => _run(_provider.load),
                child: const Text('Coba lagi'),
              ),
            )
          else if (state.records.isEmpty)
            const Center(child: Text('Tidak ada data presensi'))
          else
            for (final r in state.records)
              Card(
                child: ListTile(
                  title: Text(r.employee.name),
                  subtitle: Text(
                    'Masuk ${r.attendance.checkIn?.hourMinute ?? '-'}  '
                    'Pulang ${r.attendance.checkOut?.hourMinute ?? '-'}\n'
                    'Jam kerja ${formatWork(r.attendance.workDuration)}',
                  ),
                  isThreeLine: true,
                  trailing: UploadBadge(r.uploadStatus),
                  onTap: () => Navigator.pushNamed(
                    context,
                    AppRoutes.historyDetail,
                    arguments: r,
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
