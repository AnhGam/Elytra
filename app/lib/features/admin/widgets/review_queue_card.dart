import 'package:flutter/material.dart';

import 'package:elytra/core/theme.dart';
import 'package:elytra/features/admin/admin_models.dart';
import 'package:elytra/features/community/community_tab.dart';
import 'package:elytra/features/meal_logs/budget_view.dart';
import 'package:elytra/features/recipes/widgets/recipe_card.dart';

/// "vừa xong" / "n phút trước" / "n giờ trước" (dưới 24 giờ), sau đó
/// "hôm qua" / "n ngày trước" theo ngày lịch giờ VN.
/// [utc]: mốc UTC từ DB; [nowVn]: giờ VN hiện tại (từ `vnNow`).
String submittedAgo(DateTime utc, DateTime nowVn) {
  final at = utc.toUtc().add(const Duration(hours: 7));
  final diff = nowVn.difference(at);
  if (diff.inMinutes < 1) return 'vừa xong';
  if (diff.inMinutes < 60) return '${diff.inMinutes} phút trước';
  if (diff.inHours < 24) return '${diff.inHours} giờ trước';
  return relativeDays(utc, nowVn);
}

/// Một món trong hàng chờ (admin-01): ảnh, tên, tác giả + thời điểm gửi,
/// kcal / phần, chip "AI: …" khi đã chấm và "Gửi lại" khi từng bị từ chối.
class ReviewQueueCard extends StatelessWidget {
  const ReviewQueueCard({
    super.key,
    required this.recipe,
    required this.now,
    required this.onTap,
  });

  final PendingRecipe recipe;

  /// Giờ VN hiện tại.
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = recipe;
    final ai = r.aiReview;
    final resent = r.rejectReason?.trim().isNotEmpty ?? false;
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.outline),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox.square(
                  dimension: 72,
                  child: RecipeImage(url: r.imageUrl, iconSize: 24),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'bởi ${r.authorName} · gửi ${submittedAgo(r.submittedAt, now)}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14, color: AppColors.textMuted),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.local_fire_department_outlined,
                            size: 16, color: AppColors.primary),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            '${formatKcal(r.kcal)} kcal / phần',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (ai != null || resent) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          if (ai != null)
                            _QueueChip(
                              icon: Icons.auto_awesome,
                              label: ai.warnings.isEmpty
                                  ? 'AI: ổn'
                                  : 'AI: ${ai.warnings.length} cảnh báo',
                              bg: AppColors.fatContainer,
                              fg: AppColors.onFatContainer,
                            ),
                          if (resent)
                            const _QueueChip(
                              icon: Icons.refresh,
                              label: 'Gửi lại',
                              bg: AppColors.carbsContainer,
                              fg: AppColors.onCarbsContainer,
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right, color: AppColors.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}

class _QueueChip extends StatelessWidget {
  const _QueueChip({
    required this.icon,
    required this.label,
    required this.bg,
    required this.fg,
  });

  final IconData icon;
  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 4),
          Flexible(
            child: Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: fg)),
          ),
        ],
      ),
    );
  }
}
