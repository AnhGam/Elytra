import 'package:flutter/material.dart';

import 'package:elytra/core/theme.dart';

enum StatusKind { pending, approved, rejected, disabled }

/// Chip trạng thái món (Chờ duyệt / Đã duyệt / Bị từ chối) hoặc nguyên liệu "Đã tắt".
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.kind});

  final StatusKind kind;

  @override
  Widget build(BuildContext context) {
    final (label, icon, bg, fg, border) = switch (kind) {
      StatusKind.pending => ('Chờ duyệt', Icons.hourglass_empty, AppColors.carbsContainer,
          AppColors.onCarbsContainer, AppColors.carbsContainer),
      StatusKind.approved => ('Đã duyệt', Icons.check_circle, AppColors.primaryContainer,
          AppColors.primaryDark, AppColors.primaryContainer),
      StatusKind.rejected => ('Bị từ chối', Icons.cancel, AppColors.errorContainer,
          AppColors.onErrorContainer, AppColors.errorContainer),
      StatusKind.disabled => ('Đã tắt', Icons.close, AppColors.surface,
          AppColors.textMuted, AppColors.outlineStrong),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 4),
          Text(label,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: fg)),
        ],
      ),
    );
  }
}
