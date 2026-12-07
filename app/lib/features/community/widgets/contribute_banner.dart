import 'package:flutter/material.dart';

import 'package:elytra/core/theme.dart';

/// Thẻ "Chia sẻ công thức của bạn" ở đầu segment Cộng đồng (cong-dong-01).
/// [enabled] false: mờ đi, khoá nút (đang tải, cong-dong-03).
/// [showActions] false: ẩn hàng nút (mất mạng, cong-dong-04).
class ContributeBanner extends StatelessWidget {
  const ContributeBanner({
    super.key,
    required this.onContribute,
    required this.onMine,
    this.enabled = true,
    this.showActions = true,
  });

  final VoidCallback onContribute;
  final VoidCallback onMine;
  final bool enabled;
  final bool showActions;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primarySurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primaryOutline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: AppColors.primaryContainer,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.people, size: 22, color: AppColors.primaryDark),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Chia sẻ công thức của bạn',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Hệ thống tự tính dinh dưỡng. Món được duyệt sẽ hiện cho mọi người.',
                      style: TextStyle(
                        fontSize: 13,
                        height: 18 / 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (showActions) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: enabled ? onContribute : null,
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Đóng góp'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primaryDark,
                      foregroundColor: AppColors.surface,
                      disabledBackgroundColor: AppColors.primaryDark,
                      disabledForegroundColor: AppColors.surface,
                      minimumSize: const Size(0, 48),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      shape: const StadiumBorder(),
                      textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: enabled ? onMine : null,
                    style: OutlinedButton.styleFrom(
                      backgroundColor: AppColors.surface,
                      foregroundColor: AppColors.primaryDark,
                      disabledForegroundColor: AppColors.primaryDark,
                      side: const BorderSide(color: AppColors.outlineStrong),
                      minimumSize: const Size(0, 48),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      shape: const StadiumBorder(),
                      textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                    child: const Text('Món của tôi'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
    // Đang tải: cả thẻ nhạt đi (giữ màu gốc của nút, chỉ giảm độ đậm)
    return enabled ? card : Opacity(opacity: 0.5, child: card);
  }
}
