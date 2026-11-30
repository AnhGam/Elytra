import 'package:flutter/material.dart';

import 'package:elytra/core/theme.dart';
import 'package:elytra/features/chat/chat_models.dart';
import 'package:elytra/features/meal_logs/budget_view.dart';
import 'package:elytra/features/recipes/recipe_text.dart';
import 'package:elytra/features/recipes/widgets/recipe_card.dart';

/// Nhóm "Món khác phù hợp": `suggested_recipes[1..3]`.
class OtherRecipes extends StatelessWidget {
  const OtherRecipes({
    super.key,
    required this.recipes,
    required this.rowBuilder,
  });

  final List<SuggestedRecipe> recipes;
  final Widget Function(SuggestedRecipe r) rowBuilder;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 300),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Món khác phù hợp',
            style: TextStyle(
              fontSize: 13,
              height: 18 / 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textMuted,
            ),
          ),
          for (final r in recipes) ...[
            const SizedBox(height: 8),
            rowBuilder(r),
          ],
        ],
      ),
    );
  }
}

/// Một dòng món phụ: ảnh 48, tên, "332 kcal · P 31 g · C 41 g · F 5 g", tim.
class OtherRecipeRow extends StatelessWidget {
  const OtherRecipeRow({super.key, required this.r, this.favorite, this.onTap});

  final SuggestedRecipe r;

  /// Tim yêu thích nền sáng (gắn ở Task 8); null thì chừa chỗ 40.
  final Widget? favorite;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    // Dòng hẹp: gram làm tròn để không bị cắt chữ
    final macros =
        '${formatKcal(r.kcal)} kcal · P ${formatKcal(r.proteinG)} g · '
        'C ${formatKcal(r.carbsG)} g · F ${formatKcal(r.fatG)} g';
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.outline),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 4, 8),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 48,
                  height: 48,
                  child: RecipeImage(url: r.imageUrl, iconSize: 20),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayTitle(r.title),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 20 / 14,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      macros,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        height: 16 / 12,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              // Chừa chỗ cho tim (48 × 48) kể cả khi chưa gắn
              SizedBox(width: 48, height: 48, child: favorite),
            ],
          ),
        ),
      ),
    );
  }
}
