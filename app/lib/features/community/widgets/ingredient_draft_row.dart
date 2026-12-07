import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:elytra/core/theme.dart';
import 'package:elytra/features/community/community_models.dart';
import 'package:elytra/features/community/draft_nutrition.dart';
import 'package:elytra/features/meal_logs/budget_view.dart';

final _amountFmt = NumberFormat('#,##0.#', 'vi');

/// "150 g", "10 ml".
String formatAmount(double v, IngredientUnit u) => '${_amountFmt.format(v)} ${u.name}';

/// kcal của cả dòng (theo gam đã đổi).
double ingredientKcal(DraftIngredient i) => gramsOf(i) / 100 * i.per100.kcal;

/// Một nguyên liệu trong nháp: tên, "150 g · 249 kcal", sửa / xoá.
/// Nguyên liệu đã ngừng dùng: viền đỏ, dòng cảnh báo và nút "Thay".
class IngredientDraftRow extends StatelessWidget {
  const IngredientDraftRow({
    super.key,
    required this.ingredient,
    required this.onEdit,
    required this.onReplace,
    required this.onDelete,
    this.error,
  });

  final DraftIngredient ingredient;
  final VoidCallback? onEdit;
  final VoidCallback? onReplace;
  final VoidCallback? onDelete;

  /// Lỗi lượng của dòng (từ kiểm bước).
  final String? error;

  @override
  Widget build(BuildContext context) {
    final i = ingredient;
    final bad = i.unavailable || error != null;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 4, 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: bad ? AppColors.error : AppColors.outline),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  i.name.isEmpty ? 'Nguyên liệu' : i.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${formatAmount(i.amount, i.unit)} · ${formatKcal(ingredientKcal(i))} kcal',
                  style: const TextStyle(fontSize: 14, color: AppColors.textMuted),
                ),
                if (i.unavailable || error != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    i.unavailable ? 'Nguyên liệu không còn dùng, hãy thay hoặc xoá' : error!,
                    style: const TextStyle(fontSize: 13, color: AppColors.error),
                  ),
                ],
              ],
            ),
          ),
          if (i.unavailable)
            TextButton(
              onPressed: onReplace,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primaryDark,
                minimumSize: const Size(48, 48),
                textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
              child: const Text('Thay'),
            )
          else
            IconButton(
              tooltip: 'Sửa lượng ${i.name}',
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined, size: 22, color: AppColors.textMuted),
            ),
          IconButton(
            tooltip: 'Xoá ${i.name}',
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline, size: 22, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}
