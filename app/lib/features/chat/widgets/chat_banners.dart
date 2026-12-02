import 'package:flutter/material.dart';

import 'package:elytra/core/theme.dart';

/// "còn 12 phút"; dưới 1 phút thì "còn 45 giây".
String lockRemainingLabel(Duration d) {
  if (d.inSeconds < 60) return 'còn ${d.inSeconds < 1 ? 1 : d.inSeconds} giây';
  // Làm tròn lên để không hiện "còn 0 phút" khi vẫn khoá
  final minutes = (d.inSeconds / 60).ceil();
  return 'còn $minutes phút';
}

/// "11:48" từ giờ VN.
String clockLabel(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

/// Giờ mở khoá "11:48" từ giờ VN, làm tròn lên phút: lẻ giây thì hiện phút sau,
/// để người dùng không thử lại lúc vẫn còn khoá.
String unlockClockLabel(DateTime t) {
  final odd = t.second > 0 || t.millisecond > 0 || t.microsecond > 0;
  return clockLabel(odd ? t.add(const Duration(minutes: 1)) : t);
}

/// Banner đầu hội thoại khi không tải được lịch sử (khung 00d); vẫn chat được.
class HistoryErrorBanner extends StatelessWidget {
  const HistoryErrorBanner({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 5, 8, 5),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.outlineStrong),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            size: 20,
            color: AppColors.onCarbsContainer,
          ),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'Không tải được cuộc trò chuyện trước',
              style: TextStyle(
                fontSize: 13,
                height: 18 / 13,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          TextButton.icon(
            onPressed: onRetry,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primaryDark,
              minimumSize: const Size(48, 48),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              textStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            icon: const Icon(Icons.refresh, size: 16),
            label: const Text('Thử lại'),
          ),
        ],
      ),
    );
  }
}

/// Banner dính trên chip khi hết lượt hỏi (429, khung 11).
class RateLimitBanner extends StatelessWidget {
  const RateLimitBanner({
    super.key,
    required this.until,
    required this.remaining,
  });

  /// Giờ mở khoá (giờ VN).
  final DateTime until;
  final Duration remaining;

  @override
  Widget build(BuildContext context) {
    return _BottomBanner(
      bg: AppColors.errorContainer,
      icon: Icons.schedule,
      iconColor: AppColors.onErrorContainer,
      title: 'Bạn đã hỏi 30 lần trong 1 giờ qua.',
      body:
          'Thử lại sau ${unlockClockLabel(until)} (${lockRemainingLabel(remaining)}). '
          'Bạn vẫn xem được các món ở trên.',
      color: AppColors.onErrorContainer,
    );
  }
}

/// Banner mất mạng (khung 12).
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return const _BottomBanner(
      bg: AppColors.surfaceVariant,
      icon: Icons.wifi_off,
      iconColor: AppColors.textMuted,
      title: 'Không có kết nối mạng',
      body: 'Tin nhắn sẽ gửi khi bạn bấm Gửi lại.',
      color: AppColors.textSecondary,
    );
  }
}

class _BottomBanner extends StatelessWidget {
  const _BottomBanner({
    required this.bg,
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.body,
    required this.color,
  });

  final Color bg;
  final IconData icon;
  final Color iconColor;
  final String title;
  final String body;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: bg,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Icon(icon, size: 20, color: iconColor),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    height: 18 / 13,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  body,
                  style: TextStyle(
                    fontSize: 12,
                    height: 16 / 12,
                    fontWeight: FontWeight.w500,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Khối "Cần khai báo thể trạng" thay cho hội thoại và chip (khung 13).
class ProfileMissingBlock extends StatelessWidget {
  const ProfileMissingBlock({super.key, required this.onDeclare});

  final VoidCallback onDeclare;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.outline),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
              color: AppColors.primaryContainer,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.trending_up,
              size: 30,
              color: AppColors.primaryDark,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Cần khai báo thể trạng',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              height: 22 / 16,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Elytra cần mục tiêu calo của bạn để gợi ý món đúng lượng.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              height: 20 / 14,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              onPressed: onDeclare,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryDark,
                foregroundColor: AppColors.surface,
                shape: const StadiumBorder(),
                textStyle: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: const Text('Khai báo thể trạng'),
            ),
          ),
        ],
      ),
    );
  }
}

/// 3 bubble skeleton tĩnh khi đang tải lịch sử (khung 00b).
class HistorySkeleton extends StatelessWidget {
  const HistorySkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    Widget left(double w, double h) => Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: const BoxDecoration(
            color: AppColors.outline,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: _Block(width: w, height: h, color: AppColors.surfaceVariant),
        ),
      ],
    );
    Widget right(double w) => Align(
      alignment: Alignment.centerRight,
      child: _Block(width: w, height: 40, color: AppColors.outline),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        left(220, 64),
        const SizedBox(height: 12),
        right(140),
        const SizedBox(height: 12),
        left(260, 200),
        const SizedBox(height: 12),
        right(120),
      ],
    );
  }
}

class _Block extends StatelessWidget {
  const _Block({
    required this.width,
    required this.height,
    required this.color,
  });

  final double width;
  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(18),
      ),
    );
  }
}
