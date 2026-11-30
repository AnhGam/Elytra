import 'package:flutter/material.dart';

import 'package:elytra/core/theme.dart';
import 'package:elytra/features/chat/markdown_lite.dart';

const _bodyStyle = TextStyle(
  fontSize: 15,
  height: 22 / 15,
  color: AppColors.textPrimary,
);

/// Avatar trợ lý: tròn 28, nền `primaryContainer`, icon lấp lánh.
class AssistantAvatar extends StatelessWidget {
  const AssistantAvatar({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      decoration: const BoxDecoration(
        color: AppColors.primaryContainer,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: const Icon(
        Icons.auto_awesome,
        size: 16,
        color: AppColors.primaryDark,
      ),
    );
  }
}

/// Một lượt trợ lý: avatar bên trái, nội dung xếp dọc cách 8 (rộng tối đa 322).
class AssistantRow extends StatelessWidget {
  const AssistantRow({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AssistantAvatar(),
        const SizedBox(width: 8),
        Flexible(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 322),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < children.length; i++) ...[
                  if (i > 0) const SizedBox(height: 8),
                  children[i],
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Bubble trợ lý: nền `surface`, viền `outline`, bo 18/18/18/4, rộng tối đa 302.
class AssistantBubble extends StatelessWidget {
  const AssistantBubble({super.key, required this.child});

  /// Chữ Markdown của trợ lý.
  AssistantBubble.text(String message, {Key? key})
    : this(key: key, child: MarkdownLiteText(message));

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 302),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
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
        child: child,
      ),
    );
  }
}

/// Chữ trợ lý render bằng `markdown_lite`: đậm, "• ", "1. ".
class MarkdownLiteText extends StatelessWidget {
  const MarkdownLiteText(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final blocks = parseMarkdownLite(text);
    if (blocks.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final b in blocks)
          if (b.marker == null)
            Text.rich(mdToSpan(b, _bodyStyle))
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${b.marker} ', style: _bodyStyle),
                Expanded(child: Text.rich(mdToSpan(b, _bodyStyle))),
              ],
            ),
      ],
    );
  }
}

/// Bubble người dùng: nền `primaryDark`, chữ trắng, bo 18/18/4/18, rộng tối đa 250.
/// Lỗi gửi thì có dòng ⚠ "Chưa gửi được." và nút "Gửi lại" ([onRetry] null thì ẩn nút).
class UserBubble extends StatelessWidget {
  const UserBubble({
    super.key,
    required this.text,
    this.failed = false,
    this.onRetry,
  });

  final String text;
  final bool failed;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 250),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: const BoxDecoration(
              color: AppColors.primaryDark,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(18),
                topRight: Radius.circular(18),
                bottomRight: Radius.circular(4),
                bottomLeft: Radius.circular(18),
              ),
            ),
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 15,
                height: 22 / 15,
                color: AppColors.surface,
              ),
            ),
          ),
        ),
        if (failed)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  size: 14,
                  color: AppColors.onErrorContainer,
                ),
                const SizedBox(width: 6),
                const Text(
                  'Chưa gửi được.',
                  style: TextStyle(
                    fontSize: 12,
                    height: 16 / 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.onErrorContainer,
                  ),
                ),
                if (onRetry != null) ...[
                  const SizedBox(width: 6),
                  TextButton.icon(
                    onPressed: onRetry,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.primaryDark,
                      minimumSize: const Size(48, 48),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      tapTargetSize: MaterialTapTargetSize.padded,
                      textStyle: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    icon: const Icon(Icons.refresh, size: 14),
                    label: const Text('Gửi lại'),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

/// Ghi chú ⓘ dưới bubble khi server trả `fallback: true`.
class FallbackNote extends StatelessWidget {
  const FallbackNote({super.key});

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.info_outline, size: 14, color: AppColors.textMuted),
        SizedBox(width: 6),
        Flexible(
          child: Text(
            'AI đang bận, đây là thông tin từ dữ liệu Elytra.',
            style: TextStyle(
              fontSize: 12,
              height: 16 / 12,
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
            ),
          ),
        ),
      ],
    );
  }
}

/// Vạch ngày giữa các lượt khôi phục: "Hôm nay", "Hôm qua", "Thứ Sáu, 27/11".
class DateChip extends StatelessWidget {
  const DateChip(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.outline,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            height: 16 / 12,
            fontWeight: FontWeight.w500,
            color: AppColors.textMuted,
          ),
        ),
      ),
    );
  }
}

/// Giờ nhỏ dưới bubble (chỉ hiện khi cách lượt trước > 5 phút).
class TurnTime extends StatelessWidget {
  const TurnTime(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 12,
        height: 16 / 12,
        color: AppColors.textMuted,
      ),
    );
  }
}
