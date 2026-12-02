import 'package:flutter/material.dart';

import 'package:elytra/core/theme.dart';
import 'package:elytra/features/chat/widgets/message_bubble.dart';

/// Ba chấm "đang trả lời" trong bubble trợ lý (khung 01); [slow] thêm chữ chờ lâu (khung 14).
/// [animate] false thì chấm đứng yên (widget test: `pumpAndSettle` không treo).
class TypingIndicator extends StatefulWidget {
  const TypingIndicator({super.key, this.animate = true, this.slow = false});

  final bool animate;
  final bool slow;

  @override
  State<TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<TypingIndicator>
    with SingleTickerProviderStateMixin {
  AnimationController? _anim;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(TypingIndicator old) {
    super.didUpdateWidget(old);
    if (old.animate != widget.animate) _sync();
  }

  void _sync() {
    if (widget.animate) {
      _anim ??= AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1200),
      )..repeat();
    } else {
      _anim?.dispose();
      _anim = null;
    }
  }

  @override
  void dispose() {
    _anim?.dispose();
    super.dispose();
  }

  // Độ đậm tĩnh theo thiết kế: 100 %, 70 %, 40 %
  static const _still = [1.0, 0.7, 0.4];

  double _alpha(int i) {
    final a = _anim;
    if (a == null) return _still[i];
    // Chấm sáng lần lượt, lệch pha 1/3 vòng
    final t = (a.value - i / 3) % 1.0;
    return t < 0.5 ? 1 - t : 0.4 + (t - 0.5) * 0.2;
  }

  Widget _dots() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 3; i++) ...[
          if (i > 0) const SizedBox(width: 5),
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: AppColors.textSubtle.withValues(
                alpha: _alpha(i).clamp(0.0, 1.0),
              ),
              shape: BoxShape.circle,
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final a = _anim;
    final dots = Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.outline),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(18),
          topRight: Radius.circular(18),
          bottomRight: Radius.circular(18),
          bottomLeft: Radius.circular(4),
        ),
      ),
      child: a == null
          ? _dots()
          : AnimatedBuilder(animation: a, builder: (_, _) => _dots()),
    );
    return Semantics(
      label: 'Elytra đang trả lời',
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const AssistantAvatar(),
          const SizedBox(width: 8),
          dots,
          if (widget.slow) ...[
            const SizedBox(width: 8),
            Flexible(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 170),
                child: const Text(
                  'Elytra vẫn đang tìm món phù hợp…',
                  style: TextStyle(
                    fontSize: 12,
                    height: 16 / 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
