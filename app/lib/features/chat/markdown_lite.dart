import 'package:flutter/widgets.dart';

/// Markdown rút gọn cho tin nhắn trợ lý: in đậm (`**`), gạch đầu dòng
/// (`- `, `* ` hoặc `• `), danh sách đánh số (`1. `), tiêu đề (`#`..`###`, vẽ thành
/// dòng đậm) và `*nghiêng*` (bỏ dấu sao, không nghiêng).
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

final _bulletRe = RegExp(r'^[-•*]\s+(.*)$');
final _headingRe = RegExp(r'^#{1,3}\s+(.*)$');
// `*chữ*`: không có khoảng trắng ngay trong hai dấu sao, không thuộc `**`, và nằm ở
// ranh giới từ (trước sao mở / sau sao đóng không phải chữ, số) để `a*b*c` giữ nguyên.
final _emphasisRe = RegExp(
  r'(?<![\p{L}\p{M}\p{N}*])\*(?=[^\s*])([^*]*?[^\s*])\*(?![\p{L}\p{M}\p{N}*])',
  unicode: true,
);
final _numberedRe = RegExp(r'^(\d+\.)\s+(.*)$');

List<MdBlock> parseMarkdownLite(String s) {
  final blocks = <MdBlock>[];
  for (final raw in s.split('\n')) {
    final line = raw.trim();
    if (line.isEmpty) continue;
    final heading = _headingRe.firstMatch(line);
    final bullet = _bulletRe.firstMatch(line);
    final numbered = _numberedRe.firstMatch(line);
    final MdKind kind;
    final String? marker;
    final List<MdRun> runs;
    if (heading != null) {
      // Tiêu đề: bỏ dấu #, cả dòng đậm.
      kind = MdKind.paragraph;
      marker = null;
      final text = _parseRuns(heading.group(1)!).map((r) => r.text).join();
      runs = text.isEmpty ? const [] : [MdRun(text, true)];
    } else if (bullet != null) {
      kind = MdKind.bullet;
      marker = '•';
      runs = _parseRuns(bullet.group(1)!);
    } else if (numbered != null) {
      kind = MdKind.numbered;
      marker = numbered.group(1);
      runs = _parseRuns(numbered.group(2)!);
    } else {
      kind = MdKind.paragraph;
      marker = null;
      runs = _parseRuns(line);
    }
    if (runs.isEmpty) continue; // vd. dòng "****"
    blocks.add(MdBlock(kind, marker, runs));
  }
  return blocks;
}

/// Quét `**` theo cặp từ trái sang phải; `**` lẻ cuối cùng giữ nguyên văn.
/// Trong đoạn thường, `*chữ*` thành chữ thường không dấu sao.
List<MdRun> _parseRuns(String line) {
  final parts = line.split('**');
  if (parts.length.isEven) {
    // Số dấu ** lẻ: dấu cuối không có cặp, nối lại thành chữ thường.
    final last = parts.removeLast();
    parts[parts.length - 1] = '${parts.last}**$last';
  }
  final runs = <MdRun>[];
  for (var i = 0; i < parts.length; i++) {
    final bold = i.isOdd;
    // Đoạn thường: bỏ dấu sao của `*chữ*`.
    final text = bold ? parts[i] : parts[i].replaceAllMapped(_emphasisRe, (m) => m.group(1)!);
    if (text.isEmpty) continue;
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
