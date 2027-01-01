import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../cores/extensions/date_time_ext.dart';
import '../../../cores/themes/app_theme.dart';
import '../../../cores/widgets/app_alert.dart';
import '../../../cores/widgets/app_button.dart';
import '../../history/view/widgets/history_widget.dart';
import '../provider/upload_provider.dart';

class UploadPage extends StatefulWidget {
  const UploadPage({super.key});
  @override
  State<UploadPage> createState() => _UploadPageState();
}

class _UploadPageState extends State<UploadPage> {
  UploadProvider get _provider => context.read<UploadProvider>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _run(_provider.load));
  }

  Future<void> _run(Future<void> Function() action) async {
    final provider = _provider;
    await action();
    if (!mounted) return;
    final failed = provider.result?.failed.length ?? 0;
    final message =
        provider.error ?? (failed > 0 ? '$failed record gagal diupload' : null);
    if (message != null) {
      AppAlert.show(context, message, type: AlertType.error);
    }
  }

  Widget _countCard(String label, int count) => Expanded(
    child: Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text('$count', style: Theme.of(context).textTheme.headlineMedium),
            Text(label),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final state = context.watch<UploadProvider>();
    final waiting = state.waiting;
    final result = state.result;
    final last = state.lastUpload;
    return Scaffold(
      appBar: AppBar(title: const Text('Upload')),
      body: state.loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  children: [
                    _countCard('Pending', waiting.length),
                    _countCard('Uploaded', state.uploadedCount),
                  ],
                ),
                if (result != null) ...[
                  if (result.failed.isEmpty)
                    const Icon(
                      Icons.check_circle,
                      size: 64,
                      color: AppColors.success,
                    )
                  else
                    const Icon(
                      Icons.warning_amber,
                      size: 64,
                      color: AppColors.warning,
                    ),
                  Text(
                    'Selesai: ${result.succeeded.length} sukses, '
                    '${result.failed.length} gagal',
                    textAlign: TextAlign.center,
                  ),
                  for (final item in result.succeeded)
                    ListTile(
                      leading: const Icon(Icons.check),
                      title: Text(item.name),
                      subtitle: Text(item.date),
                    ),
                  for (final f in result.failed)
                    ListTile(
                      leading: const Icon(Icons.error, color: AppColors.error),
                      title: Text('${f.item.name} | ${f.item.date}'),
                      subtitle: Text(UploadProvider.message(f.error)),
                    ),
                ],
                const SizedBox(height: 16),
                Text(
                  'Menunggu upload',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                if (waiting.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('Tidak ada data yang menunggu'),
                  ),
                for (final item in waiting)
                  Card(
                    child: ListTile(
                      title: Text(item.name),
                      subtitle: Text(item.date),
                      trailing: UploadBadge(item.status),
                    ),
                  ),
                const SizedBox(height: 16),
                if (state.uploading) ...[
                  LinearProgressIndicator(
                    value: state.total == 0 ? null : state.done / state.total,
                  ),
                  Text(
                    '${state.done}/${state.total}',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                ],
                AppButton(
                  label: 'Upload All (${waiting.length})',
                  loading: state.uploading,
                  onPressed: waiting.isEmpty
                      ? null
                      : () => _run(_provider.upload),
                ),
                const SizedBox(height: 8),
                Text(
                  last == null
                      ? 'Belum pernah upload'
                      : 'Upload terakhir ${last.dateKey} ${last.hourMinute}',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
    );
  }
}
