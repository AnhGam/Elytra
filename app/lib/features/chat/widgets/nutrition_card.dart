import 'package:flutter/material.dart';

import 'package:elytra/core/theme.dart';
import 'package:elytra/features/chat/chat_models.dart';
import 'package:elytra/features/meal_logs/budget_view.dart';
import 'package:elytra/features/recipes/recipe_nutrition.dart';

/// Thẻ dinh dưỡng 1 phần (khung 06): kcal lớn, 3 thanh theo % năng lượng,
/// xơ, natri, chip dị ứng. Số lấy từ [ChatRecipeInfo], không lấy từ chữ AI.
class NutritionCard extends StatelessWidget {
  const NutritionCard({super.key, required this.info});

  final ChatRecipeInfo info;

  @override
  Widget build(BuildContext context) {
    final split = energySplitOf(info.proteinG, info.carbsG, info.fatG);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 300),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border.all(color: AppColors.outline),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Dinh dưỡng · 1 phần',
              style: TextStyle(
                fontSize: 13,
                height: 18 / 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  formatKcal(info.kcal),
                  style: const TextStyle(
                    fontSize: 28,
                    height: 36 / 28,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(width: 4),
                const Text(
                  'kcal',
                  style: TextStyle(
                    fontSize: 14,
                    height: 20 / 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _EnergyBar(
              label: 'Protein',
              grams: info.proteinG,
              pct: split?.proteinPct,
              labelColor: AppColors.onProteinContainer,
              color: AppColors.protein,
            ),
            const SizedBox(height: 12),
            _EnergyBar(
              label: 'Carbs',
              grams: info.carbsG,
              pct: split?.carbsPct,
              labelColor: AppColors.onCarbsContainer,
              color: AppColors.carbs,
            ),
            const SizedBox(height: 12),
            _EnergyBar(
              label: 'Fat',
              grams: info.fatG,
              pct: split?.fatPct,
              labelColor: AppColors.onFatContainer,
              color: AppColors.fat,
            ),
            const SizedBox(height: 12),
            Text(
              'Chất xơ ${formatGram(info.fiberG)} g · Natri ${formatKcal(info.sodiumMg)} mg',
              style: const TextStyle(
                fontSize: 13,
                height: 18 / 13,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
            if (info.allergens.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [for (final a in info.allergens) _AllergenChip(a)],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Một dòng macro: tên màu theo chất, "51,2 g · 40 % năng lượng", thanh dài theo %.
class _EnergyBar extends StatelessWidget {
  const _EnergyBar({
    required this.label,
    required this.grams,
    required this.pct,
    required this.labelColor,
    required this.color,
  });

  final String label;
  final double grams;
  final int? pct;
  final Color labelColor;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = pct;
    final value = p == null
        ? '${formatGram(grams)} g'
        : '${formatGram(grams)} g · $p % năng lượng';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                height: 18 / 13,
                fontWeight: FontWeight.w500,
                color: labelColor,
              ),
            ),
            const SizedBox(width: 8),
            // Chữ to / màn hẹp thì số xuống dòng thay vì tràn
            Expanded(
              child: Text(
                value,
                textAlign: TextAlign.right,
                style: const TextStyle(
                  fontSize: 13,
                  height: 18 / 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: SizedBox(
            height: 8,
            child: Stack(
              children: [
                const Positioned.fill(
                  child: ColoredBox(color: AppColors.outline),
                ),
                FractionallySizedBox(
                  widthFactor: ((p ?? 0) / 100).clamp(0.0, 1.0),
                  heightFactor: 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _AllergenChip extends StatelessWidget {
  const _AllergenChip(this.name);

  final String name;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 4, 10, 4),
      decoration: BoxDecoration(
        color: AppColors.errorContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            size: 14,
            color: AppColors.onErrorContainer,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              'Có ${name.toLowerCase()}',
              style: const TextStyle(
                fontSize: 12,
                height: 16 / 12,
                fontWeight: FontWeight.w600,
                color: AppColors.onErrorContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
