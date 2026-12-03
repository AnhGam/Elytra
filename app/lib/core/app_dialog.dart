import 'package:flutter/material.dart';

import 'package:elytra/core/theme.dart';

/// Hộp thoại chung của app (form-11, form-13, mon-cua-toi-03): nền trắng bo 24,
/// tiêu đề 20 (titleLarge), nội dung 14, nút chữ cao 48.
///
/// [confirmLabel] null: chỉ có một nút [cancelLabel] (thông báo). [destructive]:
/// nút xác nhận chữ đỏ. Trả true khi bấm xác nhận, false / null khi huỷ.
Future<bool?> showAppDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String cancelLabel,
  String? confirmLabel,
  bool destructive = false,
}) {
  TextButton button(BuildContext ctx, String label, bool value, Color color) => TextButton(
        onPressed: () => Navigator.of(ctx).pop(value),
        style: TextButton.styleFrom(
          foregroundColor: color,
          minimumSize: const Size(64, 48),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        child: Text(label),
      );
  return showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      // Màn hẹp (360): lề 24 để tiêu đề ~250 px (vd. "Bỏ công thức đang soạn?") vừa 1 dòng
      insetPadding: EdgeInsets.symmetric(
        horizontal: MediaQuery.sizeOf(ctx).width < 380 ? 24 : 40,
        vertical: 24,
      ),
      backgroundColor: AppColors.surface,
      surfaceTintColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 20,
          height: 28 / 20,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
      ),
      content: Text(
        message,
        style: const TextStyle(fontSize: 14, height: 20 / 14, color: AppColors.textSecondary),
      ),
      actions: [
        button(ctx, cancelLabel, false, AppColors.primaryDark),
        if (confirmLabel != null)
          button(ctx, confirmLabel, true,
              destructive ? AppColors.onErrorContainer : AppColors.primaryDark),
      ],
    ),
  );
}
