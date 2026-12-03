import 'package:flutter/material.dart';

import 'package:elytra/core/theme.dart';
import 'package:elytra/core/vn_date.dart';
import 'package:elytra/features/community/community_models.dart';
import 'package:elytra/features/community/widgets/status_chip.dart';
import 'package:elytra/features/meal_logs/budget_view.dart';
import 'package:elytra/features/recipes/widgets/recipe_card.dart';

StatusKind statusKindOf(RecipeStatus s) => switch (s) {
      RecipeStatus.pending => StatusKind.pending,
      RecipeStatus.approved => StatusKind.approved,
      RecipeStatus.rejected => StatusKind.rejected,
    };

/// "Gửi 01/12 · 188 kcal / phần"; món đã duyệt: "Duyệt 29/11 · …".
String myRecipeMeta(MyRecipe r) {
  final approved = r.status == RecipeStatus.approved;
  final at = approved ? (r.reviewedAt ?? r.submittedAt) : r.submittedAt;
  return [
    if (at != null) '${approved ? 'Duyệt' : 'Gửi'} ${vnDayMonth(at)}',
    if (r.kcal != null) '${formatKcal(r.kcal!)} kcal / phần',
  ].join(' · ');
}

/// Một món trong "Món của tôi" (mon-cua-toi-01).
/// Chờ duyệt: Xoá + Sửa. Bị từ chối: lý do + Xoá + "Sửa và gửi lại".
/// Đã duyệt: chevron, chạm mở món, không sửa / xoá.
class MyRecipeTile extends StatelessWidget {
  const MyRecipeTile({
    super.key,
    required this.recipe,
    this.onEdit,
    this.onDelete,
    this.onOpen,
  });

  final MyRecipe recipe;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final r = recipe;
    final approved = r.status == RecipeStatus.approved;
    final rejected = r.status == RecipeStatus.rejected;
    final reason = r.rejectReason?.trim();
    final meta = myRecipeMeta(r);
    final header = Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox.square(dimension: 64, child: RecipeImage(url: r.imageUrl, iconSize: 24)),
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
              const SizedBox(height: 4),
              StatusChip(kind: statusKindOf(r.status)),
              if (meta.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(meta, style: const TextStyle(fontSize: 14, color: AppColors.textMuted)),
              ],
            ],
          ),
        ),
        if (approved)
          const Padding(
            padding: EdgeInsets.only(left: 8),
            child: Icon(Icons.chevron_right, color: AppColors.textMuted),
          ),
      ],
    );
    final card = Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header,
          if (rejected && reason != null && reason.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              decoration: BoxDecoration(
                color: AppColors.errorContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Lý do',
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.onErrorContainer)),
                  const SizedBox(height: 2),
                  Text(
                    reason,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 14, height: 18 / 14, color: AppColors.onErrorContainer),
                  ),
                ],
              ),
            ),
          ],
          if (!approved) ...[
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline, size: 20),
                  label: const Text('Xoá'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.onErrorContainer,
                    minimumSize: const Size(48, 48),
                    textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: OutlinedButton.icon(
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined, size: 20),
                    label: Text(rejected ? 'Sửa và gửi lại' : 'Sửa',
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primaryDark,
                      side: const BorderSide(color: AppColors.outlineStrong),
                      minimumSize: const Size(0, 48),
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      shape: const StadiumBorder(),
                      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
    if (!approved) return card;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: Key('open-${r.id}'),
        onTap: onOpen,
        borderRadius: BorderRadius.circular(16),
        child: card,
      ),
    );
  }
}
