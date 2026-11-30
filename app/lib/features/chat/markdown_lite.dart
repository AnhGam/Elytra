import 'package:flutter/widgets.dart';

/// Markdown rút gọn cho tin nhắn trợ lý: chỉ có in đậm (`**`),
/// gạch đầu dòng (`- ` hoặc `• `) và danh sách đánh số (`1. `).
enum MdKind { paragraph, bullet, numbered }

class MdRun {
  const MdRun(this.text, this.bold);
  final String text;
  final bool bold;

  @override
  bool operator ==(Object other) =>
      other is MdRun && other.text == text && other.bold == bold;

  @override
  int get hashCode => Object.hash(text, bold);

  @override
  String toString() => 'MdRun($text, $bold)';
}

class MdBlock {
  const MdBlock(this.kind, this.marker, this.runs);
  final MdKind kind;

  /// `"•"` cho bullet; `"1."`, `"2."`… cho numbered; null cho đoạn văn.
  final String? marker;
  final List<MdRun> runs;
}

final _bulletRe = RegExp(r'^[-•]\s+(.*)$');
final _numberedRe = RegExp(r'^(\d+\.)\s+(.*)$');

List<MdBlock> parseMarkdownLite(String s) {
  final blocks = <MdBlock>[];
  for (final raw in s.split('\n')) {
    final line = raw.trim();
    if (line.isEmpty) continue;
    final bullet = _bulletRe.firstMatch(line);
    if (bullet != null) {
      blocks.add(MdBlock(MdKind.bullet, '•', _parseRuns(bullet.group(1)!)));
      continue;
    }
    final num = _numberedRe.firstMatch(line);
    if (num != null) {
      blocks.add(MdBlock(MdKind.numbered, num.group(1), _parseRuns(num.group(2)!)));
      continue;
    }
    blocks.add(MdBlock(MdKind.paragraph, null, _parseRuns(line)));
  }
  return blocks;
}

/// Quét `**` theo cặp từ trái sang phải; `**` lẻ cuối cùng giữ nguyên văn.
List<MdRun> _parseRuns(String line) {
  final parts = line.split('**');
  if (parts.length.isEven) {
    // Số dấu ** lẻ: dấu cuối không có cặp, nối lại thành chữ thường.
    final last = parts.removeLast();
    parts[parts.length - 1] = '${parts.last}**$last';
  }
  final runs = <MdRun>[];
  for (var i = 0; i < parts.length; i++) {
    final text = parts[i];
    if (text.isEmpty) continue;
    final bold = i.isOdd;
    if (runs.isNotEmpty && runs.last.bold == bold) {
      runs[runs.length - 1] = MdRun(runs.last.text + text, bold);
    } else {
      runs.add(MdRun(text, bold));
    }
  }
  return runs;
}

/// Không gồm marker; widget hiển thị tự vẽ marker.
TextSpan mdToSpan(MdBlock b, TextStyle base) => TextSpan(
      children: [
        for (final r in b.runs)
          TextSpan(
            text: r.text,
            style: r.bold ? base.copyWith(fontWeight: FontWeight.w700) : base,
          ),
      ],
    );
