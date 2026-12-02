import 'package:flutter/material.dart';

import 'package:elytra/core/meal_time.dart';
import 'package:elytra/core/theme.dart';
import 'package:elytra/features/chat/chat_models.dart';
import 'package:elytra/features/meal_logs/budget_view.dart';
import 'package:elytra/features/recipes/widgets/skeletons.dart';

/// Dải calo của bữa dưới app bar (từ `meal_calorie_budget` hoặc `budget` trong response).
/// Biến thể: Bình thường, Nhắc (`low`/`capped`), Đạt mục tiêu, Đã ghi, Đang tải.
/// Không có số (lỗi, chưa có hồ sơ) thì ẩn.
class BudgetStrip extends StatelessWidget {
  const BudgetStrip({
    super.key,
    required this.meal,
    required this.budget,
    required this.loading,
    this.loggedKcal,
    this.loggedRemaining,
  });

  final MealType meal;
  final MealBudget? budget;
  final bool loading;

  /// Sau "Ăn món này": kcal vừa ghi và kcal còn lại của ngày.
  final double? loggedKcal;
  final double? loggedRemaining;

  @override
  Widget build(BuildContext context) {
    final mealLabel = 'Bữa ${meal.labelVi}';
    final logged = loggedKcal;
    if (logged != null) {
      return _Strip(
        bg: AppColors.primarySurface,
        icon: Icons.local_fire_department_outlined,
        iconColor: AppColors.primaryDark,
        main: '$mealLabel · đã ghi ${formatKcal(logged)} kcal',
        mainColor: AppColors.textPrimary,
        sub: loggedRemaining == null
            ? null
            : 'còn ${formatKcal(loggedRemaining!)} kcal hôm nay',
        subColor: AppColors.textMuted,
      );
    }
    final b = budget;
    if (b == null) {
      if (!loading) return const SizedBox.shrink();
      return const _Strip(
        bg: AppColors.primarySurface,
        icon: Icons.local_fire_department_outlined,
        iconColor: AppColors.primaryDark,
        skeleton: true,
      );
    }
    final target = b.targetKcal;
    final mealMain = target == null
        ? mealLabel
        : '$mealLabel · khoảng ${formatKcal(target)} kcal';
    return switch (b.status) {
      BudgetStatus.goalReached => _Strip(
        bg: AppColors.primaryContainer,
        icon: Icons.check,
        iconColor: AppColors.primaryDark,
        main: 'Đã gần đủ calo hôm nay',
        mainColor: AppColors.primaryDark,
        sub: 'còn ${formatKcal(b.remainingKcal)} kcal',
        subColor: AppColors.primaryDark,
      ),
      BudgetStatus.low || BudgetStatus.capped => _Strip(
        bg: AppColors.carbsContainer,
        icon: Icons.warning_amber_rounded,
        iconColor: AppColors.onCarbsContainer,
        main: mealMain,
        mainColor: AppColors.onCarbsContainer,
        sub: b.status == BudgetStatus.low
            ? 'nên chọn món nhẹ'
            : 'không dồn hết phần calo bữa trước ăn thiếu',
        subColor: AppColors.onCarbsContainer,
      ),
      BudgetStatus.ok => _Strip(
        bg: AppColors.primarySurface,
        icon: Icons.local_fire_department_outlined,
        iconColor: AppColors.primaryDark,
        main: mealMain,
        mainColor: AppColors.textPrimary,
        sub: 'còn ${formatKcal(b.remainingKcal)} kcal hôm nay',
        subColor: AppColors.textMuted,
      ),
    };
  }
}

class _Strip extends StatelessWidget {
  const _Strip({
    required this.bg,
    required this.icon,
    required this.iconColor,
    this.main = '',
    this.mainColor = AppColors.textPrimary,
    this.sub,
    this.subColor = AppColors.textMuted,
    this.skeleton = false,
  });

  final Color bg;
  final IconData icon;
  final Color iconColor;
  final String main;
  final Color mainColor;
  final String? sub;
  final Color subColor;
  final bool skeleton;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 39),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        border: const Border(bottom: BorderSide(color: AppColors.outline)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: iconColor),
          const SizedBox(width: 8),
          if (skeleton)
            const SkeletonBox(width: 200, height: 12)
          else
            Expanded(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: main,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: mainColor,
                      ),
                    ),
                    if (sub != null)
                      TextSpan(
                        text: '  $sub',
                        style: TextStyle(
                          fontWeight: FontWeight.w500,
                          color: subColor,
                        ),
                      ),
                  ],
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, height: 18 / 13),
              ),
            ),
        ],
      ),
    );
  }
}
