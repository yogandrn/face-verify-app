import 'package:flutter/material.dart';

import '../../../../cores/configs/app_constants.dart';
import '../../../../cores/themes/app_theme.dart';

String formatWork(Duration? d) =>
    d == null ? '-' : '${d.inHours}j ${d.inMinutes % 60}m';

class UploadBadge extends StatelessWidget {
  const UploadBadge(this.status, {super.key});
  final String? status;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      UploadStatus.pending => ('Pending', AppColors.warning),
      UploadStatus.uploaded => ('Uploaded', AppColors.success),
      UploadStatus.failed => ('Failed', AppColors.error),
      _ => ('Belum lengkap', AppColors.secondary),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}
