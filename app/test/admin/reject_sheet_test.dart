import 'package:elytra/features/admin/widgets/reject_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  String? result = 'chưa đóng';

  Future<void> open(WidgetTester t) async {
    t.view.physicalSize = const Size(390, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    result = 'chưa đóng';
    await t.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async => result = await showRejectSheet(context),
            child: const Text('mở'),
          ),
        ),
      ),
    ));
    await t.tap(find.text('mở'));
    await t.pumpAndSettle();
  }

  FilledButton submit(WidgetTester t) =>
      t.widget<FilledButton>(find.widgetWithText(FilledButton, 'Từ chối món'));

  testWidgets('R1 < 5 ký tự thì khoá; chip ghép vào ô; bộ đếm', (t) async {
    await open(t);
    expect(submit(t).onPressed, isNull);
    await t.enterText(find.byType(TextField), 'abcd');
    await t.pump();
    expect(submit(t).onPressed, isNull);
    expect(find.text('4 / 500'), findsOneWidget);

    await t.tap(find.text('Không phải món ăn'));
    await t.pump();
    expect(find.text('abcd; Không phải món ăn'), findsOneWidget);
    expect(find.text('23 / 500'), findsOneWidget);
    expect(submit(t).onPressed, isNotNull);
    // Chip đã chọn hiện dấu tích; chạm lại không ghép thêm lần nữa
    await t.tap(find.text('Không phải món ăn'));
    await t.pump();
    expect(find.text('abcd; Không phải món ăn'), findsOneWidget);
    expect(find.byIcon(Icons.check), findsOneWidget);
  });

  testWidgets('R1b chỉ khoảng trắng không đủ 5 ký tự; trả lý do đã trim', (t) async {
    await open(t);
    await t.enterText(find.byType(TextField), '   ab   ');
    await t.pump();
    expect(submit(t).onPressed, isNull);
    await t.enterText(find.byType(TextField), '  Ảnh mờ quá  ');
    await t.pump();
    await t.tap(find.widgetWithText(FilledButton, 'Từ chối món'));
    await t.pumpAndSettle();
    expect(result, 'Ảnh mờ quá');
  });

  testWidgets('R1c ô trống chạm chip: điền câu; Huỷ trả null', (t) async {
    await open(t);
    await t.tap(find.text('Trùng món đã có'));
    await t.pump();
    expect(find.text('Trùng món đã có'), findsNWidgets(2));
    await t.tap(find.text('Huỷ'));
    await t.pumpAndSettle();
    expect(result, isNull);
  });

  testWidgets('R1d giới hạn 500 ký tự', (t) async {
    await open(t);
    await t.enterText(find.byType(TextField), 'a' * 600);
    await t.pump();
    expect(find.text('500 / 500'), findsOneWidget);
    expect(submit(t).onPressed, isNotNull);
  });
}
