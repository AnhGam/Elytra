import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:elytra/core/theme.dart';
import 'package:elytra/features/admin/admin_models.dart';
import 'package:elytra/features/recipes/recipe_search_controller.dart';

enum AiPanelState { idle, loading, done, failed }

final _pct = NumberFormat('#,##0', 'vi');

/// Nhãn 5 nấc calo / phần (`kcal_plausibility.level`).
const kKcalLevelLabels = ['Quá thấp', 'Thấp', 'Bình thường', 'Cao', 'Quá cao'];

String _percent(double p) => '${_pct.format((p * 100).round())} %';

String _two(int v) => v.toString().padLeft(2, '0');

/// "10:42" nếu chấm trong ngày (giờ VN), ngược lại "10:42 ngày 01/12".
String aiReviewedAtLabel(DateTime utc, DateTime nowVn) {
  final at = utc.toUtc().add(const Duration(hours: 7));
  final time = '${_two(at.hour)}:${_two(at.minute)}';
  final sameDay =
      at.year == nowVn.year && at.month == nowVn.month && at.day == nowVn.day;
  return sameDay ? time : '$time ngày ${_two(at.day)}/${_two(at.month)}';
}

/// Đổi mã danh mục trong ngoặc kép của cảnh báo sang tên tiếng Việt:
/// `Danh mục có thể là "mon_xao" thay vì "mon_man"` → `… "Món xào" thay vì "Món mặn"`.
String readableWarning(String w) => w.replaceAllMapped(
  RegExp(r'"([a-z_]+)"'),
  (m) =>
      kCategoryLabels.containsKey(m[1]) ? '"${categoryLabel(m[1]!)}"' : m[0]!,
);

/// Khối "AI chấm sẵn" (admin-03 / 04 / 05): chỉ trình bày, không tự gọi mạng.
class AiReviewPanel extends StatelessWidget {
  const AiReviewPanel({
    super.key,
    required this.state,
    this.review,
    required this.submittedCategory,
    required this.onRequest,
    this.taggedAllergenIds = const {},
    this.allergenNames = const {},
    required this.now,
  });

  final AiPanelState state;
  final AiReview? review;
  final String submittedCategory;

  /// "Nhờ AI chấm" / "Chấm lại" / "Thử lại".
  final VoidCallback onRequest;

  /// Dị ứng đã gắn cho món (từ nguyên liệu), để ghi "đã gắn" / "chưa gắn".
  final Set<int> taggedAllergenIds;
  final Map<int, String> allergenNames;

  /// Giờ VN hiện tại.
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('ai-panel'),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      decoration: BoxDecoration(
        color: AppColors.fatContainer,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.fatOutline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Icon(
                Icons.auto_awesome,
                size: 22,
                color: AppColors.onFatContainer,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'AI chấm sẵn',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Text(
                'Chỉ để tham khảo',
                style: TextStyle(fontSize: 14, color: AppColors.onFatContainer),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...switch (state) {
            AiPanelState.idle => [
              const Text(
                'AI kiểm tra giúp: có phải món ăn thật, danh mục, mức calo và dị ứng. '
                'Bạn vẫn là người quyết định.',
                style: TextStyle(
                  fontSize: 14,
                  height: 1.4,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 4),
              _action(Icons.auto_awesome, 'Nhờ AI chấm'),
            ],
            AiPanelState.loading => [
              const Padding(
                padding: EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: AppColors.onFatContainer,
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'AI đang chấm… thường mất 3–8 giây',
                        style: TextStyle(
                          fontSize: 15,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            AiPanelState.failed => [
              const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline,
                    size: 20,
                    color: AppColors.textMuted,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'AI đang bận, vui lòng duyệt thủ công. '
                      'Bạn vẫn duyệt hoặc từ chối được như bình thường.',
                      style: TextStyle(
                        fontSize: 15,
                        height: 1.4,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              _action(Icons.refresh, 'Thử lại'),
            ],
            AiPanelState.done => _done(review),
          },
        ],
      ),
    );
  }

  Widget _action(IconData icon, String label) => Align(
    alignment: Alignment.centerLeft,
    child: TextButton.icon(
      onPressed: state == AiPanelState.loading ? null : onRequest,
      icon: Icon(icon, size: 20),
      label: Text(label),
      style: TextButton.styleFrom(
        foregroundColor: AppColors.onFatContainer,
        minimumSize: const Size(48, 48),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
  );

  List<Widget> _done(AiReview? r) {
    if (r == null) return [_action(Icons.auto_awesome, 'Nhờ AI chấm')];
    final detected = r.detectedAllergens();
    final suggested = r.suggestedCategory;
    return [
      if (r.isDish != null)
        _row('Là món ăn', Text(_percent(r.isDish!), style: _value)),
      if (r.categoryMatches == false &&
          suggested != null &&
          suggested != submittedCategory)
        _row(
          'Danh mục',
          Text(
            'Có thể là ${categoryLabel(suggested)}'
            '${r.categoryProbability == null ? '' : ' (${_percent(r.categoryProbability!)})'}',
            textAlign: TextAlign.right,
            style: _value.copyWith(color: AppColors.onCarbsContainer),
          ),
        )
      else if (r.categoryMatches == true)
        _row(
          'Danh mục',
          Text('Khớp ${categoryLabel(submittedCategory)}', style: _value),
        ),
      if (r.kcalLevel != null)
        _row('Calo / phần', _KcalLevel(level: r.kcalLevel!)),
      if (detected.isNotEmpty)
        _row(
          'Dị ứng phát hiện',
          Text(
            [
              for (final id in detected)
                '${allergenNames[id] ?? 'Dị ứng #$id'} · '
                    '${taggedAllergenIds.contains(id) ? 'đã gắn' : 'chưa gắn'}',
            ].join('\n'),
            textAlign: TextAlign.right,
            style: _value,
          ),
        ),
      for (final w in r.warnings) _Warning(readableWarning(w)),
      const SizedBox(height: 8),
      Text(
        [
          if (r.reviewedAt != null)
            'Chấm lúc ${aiReviewedAtLabel(r.reviewedAt!, now)}.',
          'Tiêu đề và các bước do người dùng viết, đừng tin tuyệt đối vào điểm AI.',
        ].join(' '),
        style: const TextStyle(
          fontSize: 13,
          height: 1.35,
          color: AppColors.textMuted,
        ),
      ),
      _action(Icons.refresh, 'Chấm lại'),
    ];
  }

  static const _value = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  /// Nhãn trái rộng đúng theo chữ (tối đa 45% dòng, quá thì xuống dòng); giá trị
  /// chiếm phần còn lại, canh phải.
  Widget _row(String label, Widget value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: LayoutBuilder(
      builder: (context, c) => Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: c.maxWidth * 0.45),
            child: Text(
              label,
              style: const TextStyle(fontSize: 15, color: AppColors.textMuted),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Align(alignment: Alignment.centerRight, child: value),
          ),
        ],
      ),
    ),
  );
}

/// Thanh 5 nấc + nhãn mức calo.
class _KcalLevel extends StatelessWidget {
  const _KcalLevel({required this.level});
  final int level;

  @override
  Widget build(BuildContext context) {
    // Nhãn luôn 1 dòng; thanh co lại theo chỗ còn lại (mỗi nấc tối đa 16)
    return LayoutBuilder(
      builder: (context, c) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 5; i++)
            Flexible(
              child: Container(
                key: i == level ? const Key('kcal-level-on') : null,
                width: 16,
                height: 6,
                margin: EdgeInsets.only(right: i < 4 ? 4 : 0),
                decoration: BoxDecoration(
                  color: i == level ? AppColors.onFatContainer : AppColors.fatOutline,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
          const SizedBox(width: 8),
          ConstrainedBox(
            // Chừa cho thanh tối thiểu 8 px mỗi nấc (4 px thanh + 4 px khoảng cách)
            constraints: BoxConstraints(
              maxWidth: (c.maxWidth - 8 - 5 * 8).clamp(0, double.infinity),
            ),
            child: Text(
              kKcalLevelLabels[level],
              key: const Key('kcal-level-label'),
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Warning extends StatelessWidget {
  const _Warning(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: AppColors.carbsContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            size: 20,
            color: AppColors.onCarbsContainer,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 15,
                height: 1.35,
                color: AppColors.onCarbsContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
