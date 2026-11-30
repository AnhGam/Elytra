import 'package:elytra/features/chat/markdown_lite.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

List<MdRun> runs(String s) => parseMarkdownLite(s).single.runs;
const t = MdRun.new;

void main() {
  test('đậm, nhiều cặp trên một dòng', () {
    expect(runs('Món **Bún riêu**: khoảng **511 kcal**.'), [
      t('Món ', false),
      t('Bún riêu', true),
      t(': khoảng ', false),
      t('511 kcal', true),
      t('.', false),
    ]);
  });
  test('** lẻ hiện nguyên văn', () {
    expect(runs('Giá **rẻ'), [t('Giá **rẻ', false)]);
    expect(runs('**a** và **b'), [t('a', true), t(' và **b', false)]);
  });
  test('gạch đầu dòng và đánh số', () {
    final b = parseMarkdownLite('Gợi ý:\n- Nhiều đạm\n• Nấu 45 phút\n1. Sơ chế\n2. Nấu');
    expect(b.map((x) => x.kind), [
      MdKind.paragraph,
      MdKind.bullet,
      MdKind.bullet,
      MdKind.numbered,
      MdKind.numbered,
    ]);
    expect(b[1].marker, '•');
    expect(b[4].marker, '2.');
    expect(b[1].runs.single.text, 'Nhiều đạm');
  });
  test('chuỗi rỗng, dòng trống, ký tự lạ', () {
    expect(parseMarkdownLite(''), isEmpty);
    expect(parseMarkdownLite('a\n\nb'), hasLength(2));
    expect(runs('# tiêu đề _x_ [link](u)'), [t('# tiêu đề _x_ [link](u)', false)]);
  });
  test('mdToSpan: đậm dùng w700', () {
    const base = TextStyle(fontSize: 14);
    final span = mdToSpan(parseMarkdownLite('a **b**').single, base);
    final kids = span.children!.cast<TextSpan>();
    expect(kids.map((k) => k.text), ['a ', 'b']);
    expect(kids[0].style, base);
    expect(kids[1].style!.fontWeight, FontWeight.w700);
  });
}
