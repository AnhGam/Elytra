import 'package:flutter/material.dart';

import 'package:elytra/core/theme.dart';

/// Nút hành động dưới thẻ món: cao 40, bo 20, vùng chạm 48.
/// [primary] = "Ăn món này" (nền `primaryDark`); còn lại viền `outlineStrong`.
class ChatActionButton extends StatelessWidget {
  const ChatActionButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.primary = false,
    this.expand = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool primary;

  /// Giãn hết chiều ngang ô (lưới 2 × 2).
  final bool expand;

  @override
  Widget build(BuildContext context) {
    const shape = StadiumBorder();
    const padding = EdgeInsets.only(left: 12, right: 14);
    final minSize = Size(expand ? double.infinity : 0, 40);
    const text = TextStyle(
      fontSize: 14,
      height: 20 / 14,
      fontWeight: FontWeight.w600,
    );
    final iconW = Icon(icon, size: 18);
    final labelW = Text(label, maxLines: 1, overflow: TextOverflow.ellipsis);
    final button = primary
        ? FilledButton.icon(
            onPressed: onPressed,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primaryDark,
              foregroundColor: AppColors.surface,
              disabledBackgroundColor: AppColors.primaryDisabled,
              disabledForegroundColor: AppColors.surface,
              minimumSize: minSize,
              padding: padding,
              shape: shape,
              textStyle: text,
              tapTargetSize: MaterialTapTargetSize.padded,
            ),
            icon: iconW,
            label: labelW,
          )
        : OutlinedButton.icon(
            onPressed: onPressed,
            style: OutlinedButton.styleFrom(
              backgroundColor: AppColors.surface,
              foregroundColor: AppColors.textPrimary,
              iconColor: AppColors.primaryDark,
              disabledForegroundColor: AppColors.textPrimary.withValues(
                alpha: 0.4,
              ),
              disabledIconColor: AppColors.primaryDark.withValues(alpha: 0.4),
              side: const BorderSide(color: AppColors.outlineStrong),
              minimumSize: minSize,
              padding: padding,
              shape: shape,
              textStyle: text,
              tapTargetSize: MaterialTapTargetSize.padded,
            ),
            icon: iconW,
            label: labelW,
          );
    return button;
  }
}

/// Lưới 2 × 2 dưới thẻ món mới nhất: Ăn món này, Đổi món khác, Nấu thế nào?, Dinh dưỡng.
/// [enabled] false thì hiện mờ (đang chờ, đã ghi món, hoặc có lượt mới hơn).
class ActionGrid extends StatelessWidget {
  const ActionGrid({
    super.key,
    required this.enabled,
    required this.onAccept,
    required this.onSwap,
    required this.onHowToCook,
    required this.onNutrition,
  });

  final bool enabled;
  final VoidCallback onAccept;
  final VoidCallback onSwap;
  final VoidCallback onHowToCook;
  final VoidCallback onNutrition;

  @override
  Widget build(BuildContext context) {
    Widget cell(Widget w) => Expanded(child: w);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 300),
      child: Column(
        children: [
          Row(
            children: [
              cell(
                ChatActionButton(
                  icon: Icons.add,
                  label: 'Ăn món này',
                  primary: true,
                  expand: true,
                  onPressed: enabled ? onAccept : null,
                ),
              ),
              const SizedBox(width: 8),
              cell(
                ChatActionButton(
                  icon: Icons.swap_horiz,
                  label: 'Đổi món khác',
                  expand: true,
                  onPressed: enabled ? onSwap : null,
                ),
              ),
            ],
          ),
          Row(
            children: [
              cell(
                ChatActionButton(
                  icon: Icons.menu_book_outlined,
                  label: 'Nấu thế nào?',
                  expand: true,
                  onPressed: enabled ? onHowToCook : null,
                ),
              ),
              const SizedBox(width: 8),
              cell(
                ChatActionButton(
                  icon: Icons.bar_chart,
                  label: 'Dinh dưỡng',
                  expand: true,
                  onPressed: enabled ? onNutrition : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
