import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../cores/extensions/date_time_ext.dart';
import '../../../cores/route/app_routes.dart';
import '../../../cores/widgets/app_alert.dart';
import '../provider/employee_list_provider.dart';
import '../provider/safe_notifier.dart';
import 'widgets/add_employee_sheet.dart';
import 'widgets/face_badge.dart';
import 'widgets/sync_dialog.dart';

class EmployeePage extends StatefulWidget {
  const EmployeePage({super.key, this.syncOnOpen = false});
  final bool syncOnOpen;
  @override
  State<EmployeePage> createState() => _EmployeePageState();
}

class _EmployeePageState extends State<EmployeePage> {
  EmployeeListProvider get _provider => context.read<EmployeeListProvider>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => widget.syncOnOpen ? _sync() : _load(),
    );
  }

  Future<void> _load() async {
    final provider = _provider;
    await provider.load();
    final error = provider.error;
    if (mounted && error != null) {
      AppAlert.show(context, error, type: AlertType.error);
    }
  }

  Future<void> _sync() async {
    final provider = _provider;
    final navigator = Navigator.of(context, rootNavigator: true);
    unawaited(showSyncDialog(context, provider.syncProgress));
    var message = 'Sinkronisasi selesai';
    var type = AlertType.success;
    try {
      final failed = await provider.sync();
      if (failed > 0) {
        message = '$failed data gagal disinkronkan';
        type = AlertType.warning;
      }
    } catch (e) {
      message = friendlyError(e);
      type = AlertType.error;
    } finally {
      navigator.pop();
    }
    if (!mounted) return;
    AppAlert.show(context, message, type: type);
    await provider.load();
  }

  Future<void> _add() async {
    final input = await showModalBottomSheet<NewEmployee>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const AddEmployeeSheet(),
    );
    if (input == null || !mounted) return;
    final error = await _provider.add(input.employeeId, input.name);
    if (!mounted) return;
    AppAlert.show(
      context,
      error ?? 'Karyawan ditambahkan',
      type: error == null ? AlertType.success : AlertType.error,
    );
  }

  Future<void> _open(int id) async {
    await Navigator.pushNamed(context, AppRoutes.employeeDetail, arguments: id);
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<EmployeeListProvider>();
    final summary = state.summary;
    final lastSync = summary?.lastSync;
    return Scaffold(
      appBar: AppBar(title: const Text('Employee')),
      floatingActionButton: FloatingActionButton(
        onPressed: _add,
        tooltip: 'Tambah karyawan',
        child: const Icon(Icons.add),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: [
          Card(
            child: ListTile(
              title: Text(
                lastSync == null
                    ? 'Belum pernah sinkron'
                    : 'Sinkron ${lastSync.dateKey} ${lastSync.hourMinute}',
              ),
              subtitle: Text(
                '${summary?.employees ?? 0} karyawan lokal, '
                '${summary?.faces ?? 0} data wajah',
              ),
              trailing: FilledButton(
                onPressed: _sync,
                child: const Text('Sync'),
              ),
            ),
          ),
          if (state.loading)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (state.error != null)
            Center(
              child: TextButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh),
                label: const Text('Coba lagi'),
              ),
            )
          else if (state.employees.isEmpty)
            const Center(child: Text('Belum ada karyawan'))
          else
            for (final e in state.employees)
              Card(
                child: ListTile(
                  title: Text(e.name),
                  subtitle: Text(e.employeeId),
                  trailing: FaceBadge(registered: e.hasFace),
                  onTap: () => _open(e.id),
                ),
              ),
        ],
      ),
    );
  }
}
