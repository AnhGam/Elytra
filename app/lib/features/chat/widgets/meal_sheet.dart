import 'package:flutter/material.dart';

import 'package:elytra/core/meal_time.dart';
import 'package:elytra/core/theme.dart';
import 'package:elytra/features/home/widgets/meal_card.dart';

/// Sheet "Gợi ý cho bữa nào?" (khung 15); trả bữa đã chọn hoặc null.
/// [subtitles]: dòng phụ của từng bữa ("Đã ghi 410 kcal", "Khoảng 612 kcal").
Future<MealType?> showMealSheet(
  BuildContext context, {
  required MealType current,
  required Map<MealType, String> subtitles,
}) {
  return showModalBottomSheet<MealType>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => MealSheet(current: current, subtitles: subtitles),
  );
}

class MealSheet extends StatelessWidget {
  const MealSheet({super.key, required this.current, required this.subtitles});

  final MealType current;
  final Map<MealType, String> subtitles;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.outlineStrong,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Padding(
            padding: EdgeInsets.all(8),
            child: Text(
              'Gợi ý cho bữa nào?',
              style: TextStyle(
                fontSize: 19,
                height: 26 / 19,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          for (final m in MealType.values) ...[
            const SizedBox(height: 8),
            _MealRow(
              meal: m,
              selected: m == current,
              subtitle: subtitles[m],
              onTap: () => Navigator.of(context).pop(m),
            ),
          ],
        ],
      ),
    );
  }
}

class _MealRow extends StatelessWidget {
  const _MealRow({
    required this.meal,
    required this.selected,
    required this.subtitle,
    required this.onTap,
  });

  final MealType meal;
  final bool selected;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primarySurface : AppColors.surface,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 12, 8),
          child: Row(
            children: [
              MealIcon(type: meal),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bữa ${meal.labelVi}',
                      style: TextStyle(
                        fontSize: 15,
                        height: 22 / 15,
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w500,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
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
              if (selected)
                const Icon(Icons.check, size: 22, color: AppColors.primaryDark),
            ],
          ),
        ),
      ),
    );
  }
}
