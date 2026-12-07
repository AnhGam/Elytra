import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:elytra/core/theme.dart';
import 'package:elytra/features/chat/chat_models.dart';
import 'package:elytra/features/meal_logs/budget_view.dart';
import 'package:elytra/features/recipes/recipe_text.dart';
import 'package:elytra/features/recipes/widgets/recipe_card.dart';

final _portionFmt = NumberFormat('#,##0.##', 'vi');

/// "ăn 0,5 phần (~300 kcal)": số phần server gợi ý khi món vượt calo bữa.
String portionLabel(SuggestedRecipe r) =>
    'ăn ${_portionFmt.format(r.suggestedServings)} phần (~${formatKcal(r.kcal * r.suggestedServings)} kcal)';

/// Thẻ món được chọn (`suggested_recipes[0]`, khung 02). Số lấy từ JSON / catalog.
class SuggestionCard extends StatelessWidget {
  const SuggestionCard({
    super.key,
    required this.r,
    required this.showPick,
    this.favorite,
    this.onTap,
  });

  final SuggestedRecipe r;

  /// Nhãn "Elytra chọn" (chỉ ở lượt trực tiếp, không ở thẻ khôi phục).
  final bool showPick;

  /// Tim yêu thích ở góc phải trên ảnh (gắn ở Task 8); null thì để trống.
  final Widget? favorite;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final reason = r.matchReason;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 300),
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.outline),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 150,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    RecipeImage(url: r.imageUrl),
                    if (showPick)
                      const Positioned(left: 12, top: 12, child: _PickLabel()),
                    if (favorite != null)
                      Positioned(right: 4, top: 4, child: favorite!),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayTitle(r.title),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        height: 22 / 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(
                          Icons.local_fire_department_outlined,
                          size: 16,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            '${formatKcal(r.kcal)} kcal / phần',
                            style: const TextStyle(
                              fontSize: 14,
                              height: 20 / 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        if (r.totalMinutes > 0) ...[
                          const Icon(
                            Icons.schedule,
                            size: 14,
                            color: AppColors.textMuted,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            formatDuration(r.totalMinutes),
                            style: const TextStyle(
                              fontSize: 12,
                              height: 16 / 12,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        MacroPill(
                          label: 'P ${formatGram(r.proteinG)} g',
                          bg: AppColors.proteinContainer,
                          border: AppColors.proteinOutline,
                          fg: AppColors.onProteinContainer,
                        ),
                        MacroPill(
                          label: 'C ${formatGram(r.carbsG)} g',
                          bg: AppColors.carbsContainer,
                          border: AppColors.carbsOutline,
                          fg: AppColors.onCarbsContainer,
                        ),
                        MacroPill(
                          label: 'F ${formatGram(r.fatG)} g',
                          bg: AppColors.fatContainer,
                          border: AppColors.fatOutline,
                          fg: AppColors.onFatContainer,
                        ),
                      ],
                    ),
                    if (r.suggestedServings < 1) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Gợi ý: ${portionLabel(r)}',
                        style: const TextStyle(
                          fontSize: 13,
                          height: 18 / 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryDark,
                        ),
                      ),
                    ],
                    if (reason != null && reason.trim().isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        reason,
                        style: const TextStyle(
                          fontSize: 13,
                          height: 18 / 13,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PickLabel extends StatelessWidget {
  const _PickLabel();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 4, 10, 4),
      decoration: BoxDecoration(
        color: AppColors.primaryDark,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.auto_awesome, size: 14, color: AppColors.surface),
          SizedBox(width: 4),
          Text(
            'Elytra chọn',
            style: TextStyle(
              fontSize: 11,
              height: 16 / 11,
              fontWeight: FontWeight.w600,
              color: AppColors.surface,
            ),
          ),
        ],
      ),
    );
  }
}

/// Chip macro "P 51,2 g" nền màu theo chất.
class MacroPill extends StatelessWidget {
  const MacroPill({
    super.key,
    required this.label,
    required this.bg,
    required this.border,
    required this.fg,
  });

  final String label;
  final Color bg;
  final Color border;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        border: Border.all(color: border),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          height: 16 / 12,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }
}

/// Thẻ xám thay cho món không dùng được (khôi phục lịch sử):
/// "Món này không còn trên Elytra" hoặc "Không tải được món này".
class UnavailableRecipeCard extends StatelessWidget {
  const UnavailableRecipeCard({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 300),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          border: Border.all(color: AppColors.outline),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.outline,
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.restaurant,
                size: 20,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                style: const TextStyle(
                  fontSize: 13,
                  height: 18 / 13,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
