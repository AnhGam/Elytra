import 'package:flutter/material.dart';

import 'package:elytra/core/theme.dart';
import 'package:elytra/features/onboarding/body_info_rules.dart';
import 'package:elytra/features/profile/profile_labels.dart';
import 'package:elytra/features/recipes/recipe.dart';

/// Khung thẻ trắng bo 20 của tab Cá nhân.
class ProfileCard extends StatelessWidget {
  const ProfileCard({super.key, required this.child, this.padding = 16});

  final Widget child;
  final double padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.outline),
      ),
      child: child,
    );
  }
}

/// Ba chip P / C / F, vd. "P 83,2 g".
class MacroChips extends StatelessWidget {
  const MacroChips({super.key, this.proteinG, this.carbsG, this.fatG});

  final double? proteinG;
  final double? carbsG;
  final double? fatG;

  @override
  Widget build(BuildContext context) {
    Widget chip(String label, double? v, Color bg, Color fg, Color border) =>
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: border),
          ),
          child: Text(
            '$label ${v == null ? '–' : profileDecimal.format(v)} g',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: fg),
          ),
        );
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        chip('P', proteinG, AppColors.proteinContainer, AppColors.onProteinContainer,
            AppColors.proteinOutline),
        chip('C', carbsG, AppColors.carbsContainer, AppColors.onCarbsContainer,
            AppColors.carbsOutline),
        chip('F', fatG, AppColors.fatContainer, AppColors.onFatContainer,
            AppColors.fatOutline),
      ],
    );
  }
}

/// Thẻ "Thể trạng & mục tiêu": BMI, thông số, mục tiêu, calo và P/C/F.
class BodyStatsCard extends StatelessWidget {
  const BodyStatsCard({super.key, required this.profile, required this.onEdit});

  final UserNutritionProfile profile;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final p = profile;
    final h = p.heightCm;
    final w = p.weightKg;
    final bmiValue = p.bmi ?? (h != null && w != null ? bmi(h, w) : null);
    final stats = [
      if (p.gender != null) genderLabel(p.gender!),
      if (p.age != null) '${p.age} tuổi',
      if (h != null) '${profileDecimal.format(h)} cm',
      if (w != null) '${profileDecimal.format(w)} kg',
    ].join(' · ');
    final plan = [
      if (p.goal != null) goalLabel(p.goal!),
      if (p.activity != null) activitySummary(p.activity!),
    ].join(' · ');
    final kcal = p.targetKcal;
    return ProfileCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Thể trạng & mục tiêu',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: onEdit,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primaryDark,
                  minimumSize: const Size(48, 48),
                ),
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text(
                  'Chỉnh sửa',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          if (bmiValue != null) ...[
            const SizedBox(height: 8),
            const Text(
              'BMI',
              style: TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  profileBmi.format(bmiValue),
                  style: const TextStyle(
                    fontSize: 28,
                    height: 34 / 28,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  margin: const EdgeInsets.only(top: 2),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.primaryContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    bmiCategory(bmiValue),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (stats.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              stats,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
          ],
          if (plan.isNotEmpty)
            Text(
              plan,
              style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
            ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, thickness: 1, color: AppColors.outline),
          ),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Calo mục tiêu / ngày',
                  style: TextStyle(fontSize: 13, color: AppColors.textMuted),
                ),
              ),
              Text(
                kcal == null ? '–' : '${profileInt.format(kcal.round())} kcal',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          MacroChips(proteinG: p.proteinG, carbsG: p.carbsG, fatG: p.fatG),
        ],
      ),
    );
  }
}
