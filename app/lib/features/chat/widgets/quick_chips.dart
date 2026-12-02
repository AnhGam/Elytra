import 'package:flutter/material.dart';

import 'package:elytra/core/theme.dart';
import 'package:elytra/features/chat/chat_controller.dart';

/// Chip gợi ý nhanh: cao 36, bo 18, viền `outlineStrong`, vùng chạm 48.
/// Chỉ "Gợi ý món" có icon lấp lánh.
class QuickChipButton extends StatelessWidget {
  const QuickChipButton({
    super.key,
    required this.chip,
    required this.onPressed,
  });

  final QuickChip chip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final hasIcon = chip == QuickChip.suggest;
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textSecondary,
        side: const BorderSide(color: AppColors.outlineStrong),
        shape: const StadiumBorder(),
        minimumSize: const Size(0, 36),
        padding: EdgeInsets.only(left: hasIcon ? 12 : 14, right: 14),
        tapTargetSize: MaterialTapTargetSize.padded,
        textStyle: const TextStyle(
          fontSize: 13,
          height: 18 / 13,
          fontWeight: FontWeight.w500,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (hasIcon) ...[
            const Icon(
              Icons.auto_awesome,
              size: 16,
              color: AppColors.primaryDark,
            ),
            const SizedBox(width: 6),
          ],
          Text(chip.label),
        ],
      ),
    );
  }
}

/// Hàng chip cuộn ngang trên ô nhập. Chip thứ 3 bị cắt ở mép phải là cố ý.
/// [enabled] false (đang chờ, khoá 429): chip mờ 40 %.
class QuickChipRow extends StatelessWidget {
  const QuickChipRow({
    super.key,
    required this.chips,
    required this.enabled,
    required this.onTap,
  });

  final List<QuickChip> chips;
  final bool enabled;
  final void Function(QuickChip) onTap;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1 : 0.4,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
        child: Row(
          children: [
            for (var i = 0; i < chips.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              QuickChipButton(
                chip: chips[i],
                onPressed: enabled ? () => onTap(chips[i]) : null,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Chip câu mẫu xếp dọc dưới bubble ngoài phạm vi (khung 09).
class QuickChipColumn extends StatelessWidget {
  const QuickChipColumn({
    super.key,
    required this.chips,
    required this.enabled,
    required this.onTap,
  });

  final List<QuickChip> chips;
  final bool enabled;
  final void Function(QuickChip) onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final c in chips)
          QuickChipButton(chip: c, onPressed: enabled ? () => onTap(c) : null),
      ],
    );
  }
}
