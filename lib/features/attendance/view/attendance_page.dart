import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../cores/extensions/date_time_ext.dart';
import '../../../cores/route/app_routes.dart';
import '../../../cores/widgets/app_alert.dart';
import '../../../cores/widgets/app_button.dart';
import '../../master_data/data/repository/employee_repository.dart';
import '../data/model/attendance.dart';
import '../data/repository/attendance_repository.dart';
import '../provider/attendance_provider.dart';

class AttendancePage extends StatefulWidget {
  const AttendancePage({super.key, required this.employees});
  final EmployeeRepository employees;
  @override
  State<AttendancePage> createState() => _AttendancePageState();
}

class _AttendancePageState extends State<AttendancePage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final provider = context.read<AttendanceProvider>();
    await provider.load();
    final error = provider.error;
    if (mounted && error != null) {
      AppAlert.show(context, error, type: AlertType.error);
    }
  }

  Future<void> _open(EmployeeToday item) async {
    final a = item.attendance;
    final type = a?.checkIn == null
        ? AttendanceType.checkIn
        : a?.checkOut == null
        ? AttendanceType.checkOut
        : null;
    final selected = await showDialog<AttendanceType>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(item.employee.name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Masuk: ${a?.checkIn?.hourMinute ?? '-'}'),
            Text('Pulang: ${a?.checkOut?.hourMinute ?? '-'}'),
          ],
        ),
        actions: [
          if (type != null)
            AppButton(
              label: type.label,
              onPressed: () => Navigator.pop(dialog, type),
            ),
        ],
      ),
    );
    if (selected == null || !mounted) return;

    final employee = await widget.employees.findLocal(item.employee.id);
    if (!mounted) return;
    if (employee?.faceData == null) {
      AppAlert.show(
        context,
        'Data wajah belum ada. Daftarkan atau Sync dulu.',
        type: AlertType.error,
      );
      return;
    }
    final saved = await Navigator.pushNamed(
      context,
      AppRoutes.verification,
      arguments: (type: selected, employee: employee!),
    );
    if (saved == true && mounted) {
      AppAlert.show(
        context,
        '${selected.label} berhasil',
        type: AlertType.success,
      );
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AttendanceProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Attendance')),
      body: state.loading
          ? const Center(child: CircularProgressIndicator())
          : state.error != null
          ? Center(
              child: TextButton(
                onPressed: _load,
                child: const Text('Coba lagi'),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Pilih Karyawan untuk Presensi',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                if (state.items.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('Belum ada data. Sync di tab Employee.'),
                  ),
                for (final item in state.items)
                  Card(
                    child: ListTile(
                      title: Text(item.employee.name),
                      subtitle: Text(item.employee.employeeId),
                      trailing: Text(
                        (item.attendance?.status ?? DayStatus.none).label,
                      ),
                      onTap: () => _open(item),
                    ),
                  ),
              ],
            ),
    );
  }
}
