import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:elytra/core/theme.dart';
import 'package:elytra/features/meal_logs/budget_view.dart';
import 'package:elytra/features/meal_logs/meal_log_models.dart';

final _gram1 = NumberFormat('#,##0.0', 'vi');

/// Thẻ "Tạm tính mỗi phần": kcal và 3 thanh P/C/F (độ dài theo tỷ lệ năng lượng).
class DraftNutritionCard extends StatelessWidget {
  const DraftNutritionCard({super.key, required this.perServing});

  final Macros perServing;

  @override
  Widget build(BuildContext context) {
    final m = perServing;
    final energy = m.proteinG * 4 + m.carbsG * 4 + m.fatG * 9;
    double share(double kcal) => energy <= 0 ? 0 : (kcal / energy).clamp(0, 1);
    return Container(
      key: const Key('draft-nutrition'),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: BoxDecoration(
        color: AppColors.primarySurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primaryOutline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              const Expanded(
                child: Text(
                  'Tạm tính mỗi phần',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Text(
                formatKcal(m.kcal),
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(width: 6),
              const Text('kcal', style: TextStyle(fontSize: 14, color: AppColors.textMuted)),
            ],
          ),
          const SizedBox(height: 8),
          _bar('Protein', m.proteinG, share(m.proteinG * 4), AppColors.protein,
              AppColors.onProteinContainer),
          _bar('Carbs', m.carbsG, share(m.carbsG * 4), AppColors.carbs,
              AppColors.onCarbsContainer),
          _bar('Fat', m.fatG, share(m.fatG * 9), AppColors.fat, AppColors.onFatContainer),
          const SizedBox(height: 4),
          const Text(
            'Số chính thức do hệ thống tính khi gửi.',
            style: TextStyle(fontSize: 13, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }

  Widget _bar(String label, double grams, double fraction, Color color, Color text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(label,
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: text)),
              ),
              Text('${_gram1.format(grams)} g',
                  style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary)),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              height: 8,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  const ColoredBox(color: AppColors.sliderInactive),
                  FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: fraction,
                    child: ColoredBox(color: color),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
