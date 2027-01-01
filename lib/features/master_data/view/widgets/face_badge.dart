import 'package:flutter/material.dart';

import '../../../../cores/themes/app_theme.dart';

class FaceBadge extends StatelessWidget {
  const FaceBadge({super.key, required this.registered});
  final bool registered;

  @override
  Widget build(BuildContext context) {
    final color = registered ? AppColors.success : AppColors.warning;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        registered ? 'Terdaftar' : 'Belum',
        style: TextStyle(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}
