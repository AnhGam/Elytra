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
    expect(runs('#tiêu đề _x_ [link](u)'), [t('#tiêu đề _x_ [link](u)', false)]);
  });
  test('bullet dấu sao, đậm, nghiêng một sao, phép nhân', () {
    final b = parseMarkdownLite('* a');
    expect(b.single.kind, MdKind.bullet);
    expect(b.single.marker, '•');
    expect(b.single.runs, [t('a', false)]);
    expect(runs('**b**'), [t('b', true)]);
    expect(runs('*c*'), [t('c', false)]);
    expect(runs('x *c d* y'), [t('x c d y', false)]);
    expect(runs('5 * 3 = 15'), [t('5 * 3 = 15', false)]);
  });
  test('tiêu đề #, ##, ### thành một dòng đậm', () {
    expect(runs('### Tiêu đề'), [t('Tiêu đề', true)]);
    expect(runs('# A'), [t('A', true)]);
    expect(runs('## **B** c'), [t('B c', true)]);
    expect(parseMarkdownLite('### x').single.kind, MdKind.paragraph);
    expect(runs('#### bốn'), [t('#### bốn', false)]);
  });
  test('khối rỗng bị bỏ', () {
    expect(parseMarkdownLite('****'), isEmpty);
    expect(parseMarkdownLite('a\n****\nb'), hasLength(2));
  });
  test('mdToSpan: đậm dùng w700', () {
    const base = TextStyle(fontSize: 14);
    final span = mdToSpan(parseMarkdownLite('a **b**').single, base);
    final kids = span.children!.cast<TextSpan>();
    expect(kids.map((k) => k.text), ['a ', 'b']);
    expect(kids[0].style, base);
    expect(kids[1].style!.fontWeight, FontWeight.w700);
  });

  test('một sao giữa chữ giữ nguyên (ranh giới từ)', () {
    expect(runs('a*b*c'), [t('a*b*c', false)]);
    expect(runs('2*3*4 = 24'), [t('2*3*4 = 24', false)]);
    expect(runs('món*ngon*'), [t('món*ngon*', false)]);
    expect(runs('*đậm*à'), [t('*đậm*à', false)]);
    // Ranh giới là dấu câu / khoảng trắng thì vẫn bỏ dấu sao
    expect(runs('(*Ít dầu*), nhé'), [t('(Ít dầu), nhé', false)]);
    expect(runs('*ổn*.'), [t('ổn.', false)]);
  });

  test('dấu sao lẻ và trong gạch đầu dòng, tiêu đề rỗng', () {
    expect(runs('*a'), [t('*a', false)]);
    final b = parseMarkdownLite('- món *ngon* nhé').single;
    expect(b.kind, MdKind.bullet);
    expect(b.runs, [t('món ngon nhé', false)]);
    expect(parseMarkdownLite('# ****'), isEmpty);
  });
}
