import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../cores/services/sync_data_service.dart';

Future<void> showSyncDialog(
  BuildContext context,
  ValueListenable<SyncProgress> progress,
) => showDialog<void>(
  context: context,
  barrierDismissible: false,
  builder: (_) => PopScope(
    canPop: false,
    child: AlertDialog(
      title: const Text('Sinkronisasi'),
      content: ValueListenableBuilder(
        valueListenable: progress,
        builder: (_, p, __) => Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            LinearProgressIndicator(
              value: p.total == 0 ? null : p.done / p.total,
            ),
            Text('${p.status} ${p.done}/${p.total}'),
          ],
        ),
      ),
    ),
  ),
);
