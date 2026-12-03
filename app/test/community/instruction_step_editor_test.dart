import 'package:elytra/features/community/community_models.dart';
import 'package:elytra/features/community/widgets/instruction_step_editor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late List<DraftStep> steps;

  /// Dựng editor trong ListView như màn form; [onReorder] cập nhật [steps].
  Future<void> pump(WidgetTester t, int n) async {
    t.view.physicalSize = const Size(390, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    steps = [
      for (var i = 0; i < n; i++) DraftStep(key: i, title: 'Tiêu đề $i', description: 'Mô tả $i'),
    ];
    await t.pumpWidget(MaterialApp(
      home: Scaffold(
        body: StatefulBuilder(
          builder: (context, set) => ListView(
            padding: const EdgeInsets.all(24),
            children: [
              InstructionStepEditor(
                steps: steps,
                errors: const {},
                onChanged: (i, s) => set(() => steps = [...steps]..[i] = s),
                onRemove: (i) => set(() => steps = [...steps]..removeAt(i)),
                onReorder: (from, to) => set(() {
                  final l = [...steps];
                  l.insert(to, l.removeAt(from));
                  steps = l;
                }),
              ),
            ],
          ),
        ),
      ),
    ));
  }

  TextField field(WidgetTester t, String kind, int key) =>
      t.widget<TextField>(find.byKey(ValueKey('step-$kind-$key')));

  /// Kéo tay nắm của bước ở vị trí [from] tới chỗ thẻ ở vị trí [to].
  Future<void> drag(WidgetTester t, int from, int to) async {
    final handles = find.byIcon(Icons.drag_indicator);
    final start = t.getCenter(handles.at(from));
    final end = t.getCenter(handles.at(to));
    final g = await t.startGesture(start);
    await t.pump(const Duration(milliseconds: 50));
    const parts = 12;
    final delta = (end - start) / parts.toDouble();
    for (var i = 0; i < parts; i++) {
      await g.moveBy(delta + const Offset(0, 2));
      await t.pump(const Duration(milliseconds: 16));
    }
    await g.up();
    await t.pumpAndSettle();
  }

  /// Thứ tự, số thứ tự và nội dung 2 ô của mỗi bước khớp [keys].
  void expectOrder(WidgetTester t, List<int> keys) {
    expect(steps.map((s) => s.key), keys);
    for (var i = 0; i < keys.length; i++) {
      final k = keys[i];
      expect(field(t, 'title', k).controller!.text, 'Tiêu đề $k');
      expect(field(t, 'desc', k).controller!.text, 'Mô tả $k');
      // Số thứ tự trên thẻ theo vị trí mới
      final card = find.ancestor(
          of: find.byKey(ValueKey('step-title-$k')), matching: find.byType(Row)).last;
      expect(find.descendant(of: card, matching: find.text('${i + 1}')), findsOneWidget);
    }
  }

  testWidgets('E1 ô đang focus, kéo bước 1 xuống vị trí 3: không lỗi, đúng thứ tự, giữ controller',
      (t) async {
    await pump(t, 4);
    final before = {
      for (var k = 0; k < 4; k++) k: (field(t, 'title', k).controller, field(t, 'desc', k).controller),
    };
    await t.tap(find.byKey(const ValueKey('step-desc-0')));
    await t.pump();
    expect(field(t, 'desc', 0).focusNode?.hasFocus ?? FocusManager.instance.primaryFocus != null,
        isTrue);

    await drag(t, 0, 2);

    expect(t.takeException(), isNull);
    expectOrder(t, [1, 2, 0, 3]);
    for (var k = 0; k < 4; k++) {
      expect(identical(field(t, 'title', k).controller, before[k]!.$1), isTrue);
      expect(identical(field(t, 'desc', k).controller, before[k]!.$2), isTrue);
    }
    // Bỏ focus khi bắt đầu kéo (bàn phím đóng)
    expect(FocusManager.instance.primaryFocus?.context?.widget is EditableText, isFalse);
  });

  testWidgets('E2 kéo khi bàn phím đang mở (viewInsets) không lỗi', (t) async {
    await pump(t, 4);
    t.view.viewInsets = const FakeViewPadding(bottom: 300);
    await t.tap(find.byKey(const ValueKey('step-title-1')));
    await t.pump();
    await drag(t, 1, 0);
    expect(t.takeException(), isNull);
    expectOrder(t, [1, 0, 2, 3]);
  });

  testWidgets('E3 xoá bước giữa rồi kéo', (t) async {
    await pump(t, 4);
    await t.tap(find.byTooltip('Xoá bước 2'));
    await t.pumpAndSettle();
    expectOrder(t, [0, 2, 3]);
    await t.tap(find.byKey(const ValueKey('step-title-3')));
    await t.pump();
    await drag(t, 2, 0);
    expect(t.takeException(), isNull);
    expectOrder(t, [3, 0, 2]);
  });

  testWidgets('E4 ô tiêu đề 2 dòng, ô mô tả nhiều dòng, gợi ý mới', (t) async {
    await pump(t, 1);
    final title = field(t, 'title', 0);
    final desc = field(t, 'desc', 0);
    expect(title.maxLines, 2);
    expect(desc.maxLines, isNull);
    expect(desc.minLines, 2);
    // Có chữ: không đặt gợi ý (để ô không chừa chỗ cho gợi ý 2 dòng)
    expect(title.decoration!.hintText, isNull);
    await t.enterText(find.byKey(const ValueKey('step-title-0')), '');
    await t.enterText(find.byKey(const ValueKey('step-desc-0')), '');
    await t.pump();
    expect(field(t, 'title', 0).decoration!.hintText, 'Tên bước (tuỳ chọn), vd. Sơ chế');
    expect(field(t, 'desc', 0).decoration!.hintText, 'Mô tả cách làm (bắt buộc)');
  });

  testWidgets('E5 mô tả nằm ngay dưới tên bước (không chừa dòng bộ đếm)', (t) async {
    await pump(t, 1);
    final title = t.getRect(find.descendant(
        of: find.byKey(const ValueKey('step-title-0')), matching: find.byType(EditableText)));
    final desc = t.getRect(find.descendant(
        of: find.byKey(const ValueKey('step-desc-0')), matching: find.byType(EditableText)));
    expect(desc.left, title.left);
    expect(desc.top - title.bottom, lessThanOrEqualTo(4));
  });
}
