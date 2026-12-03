import 'package:elytra/features/recipes/recipe_repository.dart';
import 'package:flutter_test/flutter_test.dart';

List<Map<String, dynamic>> rowsRange(int from, int to,
        {int? total, String? title}) =>
    [
      for (var i = from; i < to; i++)
        {'id': 'r$i', 'title': title ?? 'Món $i', 'total_count': ?total},
    ];

Future<({int rows, int calls})> pages(int n, {bool withTotal = true}) async {
  var calls = 0;
  final r = await fetchAllPages((p) async {
    calls++;
    final from = (p - 1) * 100;
    if (n >= 99999) {
      // trang nào cũng đủ 100 dòng, id không trùng
      return rowsRange(from, from + 100, total: withTotal ? n : null);
    }
    final to = (from + 100).clamp(0, n);
    return rowsRange(from.clamp(0, n), to, total: withTotal ? n : null);
  });
  return (rows: r.length, calls: calls);
}

void main() {
  test('P1 0 món: 1 lần gọi', () async {
    expect(await pages(0), (rows: 0, calls: 1));
  });
  test('P2 100 món: total_count 100 thì dừng sau trang 1', () async {
    expect(await pages(100), (rows: 100, calls: 1));
  });
  test('P3 101 món: 2 trang', () async {
    expect(await pages(101), (rows: 101, calls: 2));
  });
  test('P4 250 món: 3 trang', () async {
    expect(await pages(250), (rows: 250, calls: 3));
  });
  test('P5 total_count thiếu: dừng khi trang < 100', () async {
    expect(await pages(150, withTotal: false), (rows: 150, calls: 2));
  });
  test('P6 total_count 99999, trang nào cũng đủ 100 dòng: chạm trần, đúng 10 lần gọi',
      () async {
    expect(await pages(99999), (rows: 1000, calls: 10));
  });
  test('P7 trang 2 lặp lại 1 dòng của trang 1: không trùng id, giữ dòng gặp trước',
      () async {
    final r = await fetchAllPages((p) async => p == 1
        ? rowsRange(0, 100, total: 150)
        : [
            rowsRange(99, 100, total: 150, title: 'mới').single,
            ...rowsRange(100, 149, total: 150),
          ]);
    expect(r.map((e) => e['id']).toSet(), hasLength(r.length));
    expect(r.length, 149);
    expect(r[99]['title'], isNot('mới'));
  });
}
