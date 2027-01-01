import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../cores/route/app_routes.dart';
import '../../../cores/widgets/app_alert.dart';
import '../../../cores/widgets/app_button.dart';
import '../provider/employee_detail_provider.dart';
import 'widgets/face_badge.dart';

class EmployeeDetailPage extends StatefulWidget {
  const EmployeeDetailPage({super.key});
  @override
  State<EmployeeDetailPage> createState() => _EmployeeDetailPageState();
}

class _EmployeeDetailPageState extends State<EmployeeDetailPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final provider = context.read<EmployeeDetailProvider>();
    await provider.load();
    final error = provider.error;
    if (mounted && error != null) {
      AppAlert.show(context, error, type: AlertType.error);
    }
  }

  String _initials(String name) => name
      .trim()
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty)
      .take(2)
      .map((word) => word.characters.first.toUpperCase())
      .join();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<EmployeeDetailProvider>();
    final e = state.employee;
    final photo = state.photo;
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Karyawan')),
      body: state.loading
          ? const Center(child: CircularProgressIndicator())
          : e == null
          ? Center(
              child: TextButton(
                onPressed: _load,
                child: const Text('Coba lagi'),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Center(
                  child: CircleAvatar(
                    radius: 56,
                    child: Text(
                      _initials(e.name),
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  e.name,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                Text(e.employeeId, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                Card(
                  child: ListTile(
                    title: const Text('Registrasi wajah'),
                    trailing: FaceBadge(registered: e.hasFace),
                  ),
                ),
                if (photo != null) ...[
                  const SizedBox(height: 16),
                  Center(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.memory(
                        photo,
                        width: 160,
                        height: 160,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                AppButton(
                  label: e.hasFace ? 'Perbarui Wajah' : 'Daftarkan Wajah',
                  // daftar wajah hanya online
                  onPressed: state.offline
                      ? null
                      : () async {
                          final saved = await Navigator.pushNamed(
                            context,
                            AppRoutes.registerFace,
                            arguments: e,
                          );
                          if (saved == true && mounted) await _load();
                        },
                ),
              ],
            ),
    );
  }
}
