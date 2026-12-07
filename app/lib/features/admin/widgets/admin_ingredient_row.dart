import 'package:flutter/material.dart';

import 'package:elytra/core/theme.dart';
import 'package:elytra/features/admin/admin_models.dart';
import 'package:elytra/features/meal_logs/budget_view.dart';

/// Một nguyên liệu trong danh sách admin (admin-09): tên, "mã · nhóm",
/// kcal / 100 g và công tắc bật / tắt. Dòng đã tắt chữ mờ.
class AdminIngredientRow extends StatelessWidget {
  const AdminIngredientRow({
    super.key,
    required this.ingredient,
    required this.categoryName,
    required this.onToggle,
    required this.onTap,
  });

  final AdminIngredient ingredient;
  final String? categoryName;
  final ValueChanged<bool> onToggle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final i = ingredient;
    final on = i.isActive;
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
          padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      i.nameVi,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: on ? AppColors.textPrimary : AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [i.code, ?categoryName].join(' · '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14, color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    formatKcal(i.kcal),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: on ? AppColors.textPrimary : AppColors.textMuted,
                    ),
                  ),
                  const Text(
                    'kcal/100 g',
                    style: TextStyle(fontSize: 13, color: AppColors.textMuted),
                  ),
                ],
              ),
              const SizedBox(width: 8),
              Semantics(
                label: 'Đang dùng ${i.nameVi}',
                child: Switch(
                  value: on,
                  onChanged: onToggle,
                  activeTrackColor: AppColors.primaryDark,
                  activeThumbColor: AppColors.surface,
                  inactiveTrackColor: AppColors.surface,
                  inactiveThumbColor: AppColors.textSecondary,
                  trackOutlineColor: WidgetStateProperty.resolveWith(
                    (s) => s.contains(WidgetState.selected)
                        ? AppColors.primaryDark
                        : AppColors.textSecondary,
                  ),
                  thumbIcon: WidgetStateProperty.resolveWith(
                    (s) => s.contains(WidgetState.selected)
                        ? const Icon(Icons.check, color: AppColors.primaryDark)
                        : null,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
