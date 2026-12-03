import 'dart:async';
import 'dart:typed_data';

import 'package:elytra/features/community/community_errors.dart';
import 'package:elytra/features/community/community_models.dart';
import 'package:elytra/features/community/my_recipes_store.dart';
import 'package:elytra/features/community/submit_recipe_controller.dart';
import 'package:elytra/features/community/submit_recipe_screen.dart';
import 'package:elytra/features/community/widgets/recipe_image_picker.dart';
import 'package:elytra/features/meal_logs/meal_log_models.dart';
import 'package:elytra/features/recipes/recipe_catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/community_fixtures.dart';
import '../helpers/fake_community_repository.dart';
import '../helpers/fake_food_search_repository.dart';
import '../helpers/fake_recipe_repository.dart';
import '../helpers/test_app.dart';

FoodHit hit(String id, String name, {double kcal = 100}) => FoodHit(
      id: id,
      kind: FoodKind.ingredient,
      name: name,
      per100: Macros(kcal: kcal, proteinG: 10, carbsG: 10, fatG: 5),
    );

RecipeDraft draft({String? id, String? reason, bool unavailableB = false}) => RecipeDraft(
      id: id,
      title: 'Bánh xèo chay',
      category: 'mon_chay',
      rejectReason: reason,
      ingredients: [
        di('a', 150, IngredientUnit.g),
        di('b', 200, IngredientUnit.g).copyWith(unavailable: unavailableB),
      ],
      steps: const [DraftStep(key: 0, title: 'Sơ chế', description: 'Rửa rau')],
    );

void main() {
  late FakeCommunityRepository repo;
  late FakeFoodSearchRepository search;
  late MyRecipesStore store;

  setUp(() {
    repo = FakeCommunityRepository();
    search = FakeFoodSearchRepository()
      ..ingredients = [hit('c', 'Giá đỗ'), hit('d', 'Nấm rơm', kcal: 30)];
    store = MyRecipesStore(repo: repo);
  });

  tearDown(() => store.dispose());

  void phone(WidgetTester t) {
    t.view.physicalSize = const Size(390, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
  }

  /// Dựng form với controller [c] (nếu null: tạo mới).
  Future<SubmitRecipeController> pumpForm(
    WidgetTester t, {
    String? editId,
    SubmitRecipeController? c,
    PickImage? pickImage,
  }) async {
    phone(t);
    // Dựng lại từ đầu (không giữ State của form trước trong cùng test)
    await t.pumpWidget(const SizedBox());
    final ctl = c ??
        SubmitRecipeController(repo: repo, store: store, editId: editId);
    await t.pumpWidget(MaterialApp(
      home: MyRecipesScope(
        store: store,
        child: SubmitRecipeScreen(
          editId: editId,
          create: () => ctl,
          search: search,
          pickImage: pickImage,
        ),
      ),
    ));
    await t.pumpAndSettle();
    return ctl;
  }

  testWidgets('W1b admin sửa món: gửi gặp INGREDIENT_NOT_FOUND, dòng đã tắt có "Thay"',
      (t) async {
    repo.drafts['x'] = RecipeDraft(
      id: 'x',
      title: 'Bánh xèo chay',
      category: 'mon_chay',
      imageUrl: 'https://x/user-recipe-images/u/a.jpg',
      ingredients: [di('a', 150, IngredientUnit.g), di('b', 200, IngredientUnit.g)],
      steps: const [DraftStep(key: 0, title: 'Sơ chế', description: 'Rửa rau')],
    );
    // Admin đọc được cả nguyên liệu đã tắt
    repo.ingredientRows = [
      for (final (id, on) in [('a', true), ('b', false)])
        {'id': id, 'name_vi': 'Nguyên liệu $id', 'calories_per_100g': 100, 'is_active': on},
    ];
    repo.failOnce['submit'] = const IngredientUnavailable();
    await pumpForm(t, editId: 'x');
    expect(find.text('Thay'), findsNothing);
    await t.tap(find.byKey(const Key('step-tab-2')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('primary-action')));
    await t.pumpAndSettle();
    expect(find.text('Bước 2/3'), findsOneWidget);
    expect(find.text('Nguyên liệu không còn dùng, hãy thay hoặc xoá'), findsOneWidget);
    expect(find.text('Thay'), findsOneWidget);
  });

  testWidgets('W1 sửa món bị từ chối: banner lý do ở bước 1; dòng ngừng dùng có "Thay"',
      (t) async {
    repo.drafts['x'] =
        draft(id: 'x', reason: 'Khối lượng dầu quá nhiều', unavailableB: true);
    await pumpForm(t, editId: 'x');

    expect(find.text('Sửa công thức'), findsOneWidget);
    expect(find.text('Bước 1/3'), findsOneWidget);
    expect(find.text('Lần trước bị từ chối'), findsOneWidget);
    expect(find.text('Khối lượng dầu quá nhiều'), findsOneWidget);
    expect(find.text('Bánh xèo chay'), findsOneWidget);

    // Sửa món: nhảy thẳng tới bước 3 được; "Gửi duyệt" khoá vì còn dòng ngừng dùng
    await t.tap(find.byKey(const Key('step-tab-2')));
    await t.pumpAndSettle();
    expect(find.text('Bước 3/3'), findsOneWidget);
    final send = t.widget<ButtonStyleButton>(find.byKey(const Key('primary-action')));
    expect(send.onPressed, isNull);

    await t.tap(find.byKey(const Key('step-tab-1')));
    await t.pumpAndSettle();
    expect(find.text('Nguyên liệu không còn dùng, hãy thay hoặc xoá'), findsOneWidget);
    await t.tap(find.text('Thay'));
    await t.pumpAndSettle();
    expect(find.text('Thay nguyên liệu'), findsOneWidget);
    await t.tap(find.text('Giá đỗ'));
    await t.pumpAndSettle();

    // Giữ lượng và đơn vị cũ, hết cảnh báo
    expect(find.text('Nguyên liệu không còn dùng, hãy thay hoặc xoá'), findsNothing);
    expect(find.text('Giá đỗ'), findsOneWidget);
    expect(find.text('200 g · 200 kcal'), findsOneWidget);

    await t.tap(find.byKey(const Key('step-tab-2')));
    await t.pumpAndSettle();
    final send2 = t.widget<ButtonStyleButton>(find.byKey(const Key('primary-action')));
    expect(send2.onPressed, isNotNull);
  });

  testWidgets('W1b deep link món đã duyệt: "Món đã duyệt không sửa được"', (t) async {
    repo.failOnce['loadDraft'] = const RecipeLocked();
    await pumpForm(t, editId: 'x');
    expect(find.text('Món đã duyệt không sửa được'), findsOneWidget);
    expect(find.text('Thử lại'), findsNothing);
  });

  testWidgets('W2 back khi có thay đổi → "Bỏ công thức đang soạn?"; Bỏ thì xoá ảnh vừa tải',
      (t) async {
    phone(t);
    final catalog = RecipeCatalog(repo: FakeRecipeRepository());
    addTearDown(catalog.dispose);
    final router = await pumpTestApp(t,
        auth: FakeAuth(isLoggedIn: true), catalog: catalog, community: repo, myRecipes: store);
    unawaited(router.push('/community/new'));
    await t.pumpAndSettle();
    expect(find.text('Đóng góp công thức'), findsOneWidget);

    // Chưa sửa gì: đóng ngay, không hỏi
    await t.tap(find.byTooltip('Đóng'));
    await t.pumpAndSettle();
    expect(find.text('Đóng góp công thức'), findsNothing);

    unawaited(router.push('/community/new'));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('title-field')), 'Trứng chiên');
    await t.pump();
    await t.tap(find.byTooltip('Đóng'));
    await t.pumpAndSettle();
    expect(find.text('Bỏ công thức đang soạn?'), findsOneWidget);
    expect(find.text('Nội dung bạn đã nhập sẽ mất. Ảnh đã tải lên cũng bị xoá.'),
        findsOneWidget);
    // Hộp thoại chung: tiêu đề cỡ 20 (titleLarge)
    expect(t.widget<Text>(find.text('Bỏ công thức đang soạn?')).style?.fontSize, 20);

    await t.tap(find.text('Tiếp tục soạn'));
    await t.pumpAndSettle();
    expect(find.text('Trứng chiên'), findsOneWidget);

    await t.tap(find.byTooltip('Đóng'));
    await t.pumpAndSettle();
    await t.tap(find.text('Bỏ'));
    await t.pumpAndSettle();
    expect(find.text('Đóng góp công thức'), findsNothing);
    expect(repo.deleteImageCalls, isEmpty);
  });

  testWidgets('W2b ảnh: sheet Chụp ảnh / Thư viện, upload, bỏ nháp xoá ảnh', (t) async {
    final picked = <ImageSource>[];
    final c = await pumpForm(t, pickImage: (s) async {
      picked.add(s);
      return PickedImage(name: 'a.png', bytes: Uint8List(10));
    });
    expect(find.text('Thêm ảnh món'), findsOneWidget);
    await t.tap(find.byKey(const Key('image-empty')));
    await t.pumpAndSettle();
    expect(find.text('Ảnh món'), findsOneWidget);
    expect(find.text('Chụp ảnh'), findsOneWidget);
    expect(find.text('Chọn từ thư viện'), findsOneWidget);
    await t.tap(find.text('Chọn từ thư viện'));
    await t.pumpAndSettle();
    expect(picked, [ImageSource.gallery]);
    expect(repo.uploadCalls, 1);
    expect(c.draft.imageUrl, 'https://x/user-recipe-images/u/1.png');
    expect(find.text('Đổi ảnh'), findsOneWidget);

    // Ảnh quá lớn: trạng thái lỗi, không upload
    final big = await pumpForm(t, pickImage: (_) async =>
        PickedImage(name: 'b.jpg', bytes: Uint8List(6 * 1024 * 1024)));
    await t.tap(find.byKey(const Key('image-empty')));
    await t.pumpAndSettle();
    await t.tap(find.text('Chụp ảnh'));
    await t.pumpAndSettle();
    expect(find.text('Ảnh lớn hơn 5 MB'), findsOneWidget);
    expect(find.text('Chọn ảnh khác'), findsOneWidget);
    expect(big.draft.imageUrl, isNull);
  });

  testWidgets('W3 sheet nhập lượng: đổi g/ml, chip 50/100/200/500', (t) async {
    final c = SubmitRecipeController(repo: repo, store: store);
    c.update((d) => d.copyWith(title: 'Bánh xèo', category: 'mon_chay'));
    await pumpForm(t, c: c);
    await t.tap(find.text('Tiếp: Nguyên liệu'));
    await t.pumpAndSettle();
    expect(find.text('Bước 2/3'), findsOneWidget);
    expect(find.text('0 / 40'), findsOneWidget);

    await t.tap(find.text('Thêm nguyên liệu'));
    await t.pumpAndSettle();
    expect(find.text('Số liệu cho 100 g phần ăn được'), findsOneWidget);
    await t.tap(find.text('Giá đỗ'));
    await t.pumpAndSettle();

    expect(find.text('Thêm vào công thức'), findsOneWidget);
    for (final q in ['50 g', '100 g', '200 g', '500 g']) {
      expect(find.text(q), findsOneWidget);
    }
    await t.tap(find.byKey(const Key('quick-200')));
    await t.pump();
    expect(find.textContaining('≈ 200 kcal'), findsOneWidget);
    await t.tap(find.byKey(const Key('unit-ml')));
    await t.pump();
    expect(find.text('200 ml'), findsOneWidget);

    // Lượng quá lớn: khoá nút
    await t.enterText(find.byKey(const Key('amount-field')), '6000');
    await t.pump();
    expect(find.text('Tối đa 5.000'), findsOneWidget);
    await t.enterText(find.byKey(const Key('amount-field')), '200');
    await t.pump();
    await t.tap(find.text('Thêm vào công thức'));
    await t.pumpAndSettle();

    expect(c.draft.ingredients.single.unit, IngredientUnit.ml);
    expect(find.text('200 ml · 200 kcal'), findsOneWidget);
    expect(find.text('1 / 40'), findsOneWidget);

    // Chưa đủ 2 nguyên liệu: không qua bước 3
    await t.tap(find.text('Tiếp: Cách làm'));
    await t.pumpAndSettle();
    expect(find.text('Cần ít nhất 2 nguyên liệu'), findsOneWidget);
    expect(find.text('Bước 2/3'), findsOneWidget);
  });

  testWidgets('W4 thẻ tạm tính đổi ngay khi sửa lượng', (t) async {
    final c = SubmitRecipeController(repo: repo, store: store);
    c.update((_) => draft());
    await pumpForm(t, c: c);
    await t.tap(find.byKey(const Key('step-tab-1')));
    await t.pumpAndSettle();
    final card = find.byKey(const Key('draft-nutrition'));
    // (150 + 200) kcal / 2 phần
    expect(find.descendant(of: card, matching: find.text('175')), findsOneWidget);

    await t.tap(find.byTooltip('Sửa lượng Nguyên liệu a'));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('amount-field')), '300');
    await t.pump();
    await t.tap(find.text('Lưu thay đổi'));
    await t.pumpAndSettle();
    expect(find.descendant(of: card, matching: find.text('250')), findsOneWidget);
  });

  testWidgets('W5 nút icon có Semantics (ensureSemantics)', (t) async {
    final sem = t.ensureSemantics();
    // Nút có tooltip: cây ngữ nghĩa mang tooltip đó
    void hasTip(String tip) =>
        expect(t.getSemantics(find.byTooltip(tip)).tooltip, tip);
    final c = SubmitRecipeController(repo: repo, store: store);
    c.update((_) => draft());
    await pumpForm(t, c: c);
    hasTip('Đóng');
    hasTip('Tăng khẩu phần');
    hasTip('Giảm khẩu phần');

    await t.tap(find.byKey(const Key('step-tab-2')));
    await t.pumpAndSettle();
    expect(find.bySemanticsLabel('Kéo để đổi thứ tự bước 1'), findsOneWidget);
    await t.tap(find.text('Thêm bước'));
    await t.pumpAndSettle();
    hasTip('Xoá bước 2');
    await t.tap(find.byTooltip('Xoá bước 2'));
    await t.pumpAndSettle();
    expect(c.draft.steps.length, 1);
    await t.tap(find.byKey(const Key('step-tab-1')));
    await t.pumpAndSettle();
    hasTip('Xoá Nguyên liệu a');
    hasTip('Sửa lượng Nguyên liệu a');
    await t.tap(find.byTooltip('Xoá Nguyên liệu a'));
    await t.pumpAndSettle();
    expect(c.draft.ingredients.length, 1);

    sem.dispose();
  });

  testWidgets('W6 gửi: "Đang gửi…" khoá nút, xong hiện "Đã gửi!" với số server', (t) async {
    final c = SubmitRecipeController(repo: repo, store: store);
    c.update((_) => draft());
    repo.submitResult = SubmitResult.fromJson(submitResultJson);
    repo.submitGate = Completer();
    await pumpForm(t, c: c);
    await t.tap(find.byKey(const Key('step-tab-2')));
    await t.pumpAndSettle();
    expect(find.text('Món sẽ được quản trị viên kiểm tra trước khi hiện cho mọi người.'),
        findsOneWidget);
    await t.tap(find.text('Gửi duyệt'));
    await t.pump();
    await t.pump();
    expect(find.text('Đang gửi…'), findsOneWidget);
    final btn = t.widget<ButtonStyleButton>(find.byKey(const Key('primary-action')));
    expect(btn.onPressed, isNull);

    repo.submitGate!.complete();
    await t.pumpAndSettle();
    expect(find.text('Đã gửi!'), findsOneWidget);
    expect(find.text('285'), findsOneWidget);
    expect(find.text('P 18,0 g'), findsOneWidget);
    expect(find.text('Xem Món của tôi'), findsOneWidget);
    expect(find.text('Về Cộng đồng'), findsOneWidget);
    expect(repo.submitCalls.length, 1);
  });

  testWidgets('W7 VALIDATION_ERROR: banner, về bước 1, lỗi dưới ô; sửa ô thì mất', (t) async {
    final c = SubmitRecipeController(repo: repo, store: store);
    c.update((_) => draft());
    repo.failOnce['submit'] = const FieldFailure(field: 'title', step: 0);
    await pumpForm(t, c: c);
    await t.tap(find.byKey(const Key('step-tab-2')));
    await t.pumpAndSettle();
    await t.tap(find.text('Gửi duyệt'));
    await t.pumpAndSettle();
    expect(find.text('Bước 1/3'), findsOneWidget);
    expect(find.text('Một số thông tin chưa hợp lệ'), findsOneWidget);
    expect(find.text('Tên món cần 3–120 ký tự'), findsOneWidget);
    await t.enterText(find.byKey(const Key('title-field')), 'Bánh xèo chay ngon');
    await t.pump();
    expect(find.text('Tên món cần 3–120 ký tự'), findsNothing);
    expect(find.text('Một số thông tin chưa hợp lệ'), findsNothing);
  });

  testWidgets('W8 RATE_LIMITED: hộp thoại "Đã đủ 5 món hôm nay", giữ nháp', (t) async {
    final c = SubmitRecipeController(repo: repo, store: store);
    c.update((_) => draft());
    repo.failOnce['submit'] = const RateLimited();
    await pumpForm(t, c: c);
    await t.tap(find.byKey(const Key('step-tab-2')));
    await t.pumpAndSettle();
    await t.tap(find.text('Gửi duyệt'));
    await t.pumpAndSettle();
    expect(find.text('Đã đủ 5 món hôm nay'), findsOneWidget);
    await t.tap(find.text('Đã hiểu'));
    await t.pumpAndSettle();
    expect(find.text('Bước 3/3'), findsOneWidget);
    expect(find.text('Sơ chế'), findsOneWidget);
  });

  testWidgets('W9 bước có tiêu đề mà thiếu mô tả: lỗi dưới ô mô tả và cuộn tới bước đó',
      (t) async {
    final c = SubmitRecipeController(repo: repo, store: store);
    c.update((_) => draft().copyWith(steps: [
          for (var i = 0; i < 6; i++)
            DraftStep(key: i, title: 'Bước $i', description: i == 5 ? '' : 'Làm $i'),
        ]));
    await pumpForm(t, c: c);
    t.view.physicalSize = const Size(390, 700);
    await t.pump();
    await t.tap(find.byKey(const Key('step-tab-2')));
    await t.pumpAndSettle();
    expect(find.text('Nhập mô tả bước').hitTestable(), findsNothing);
    await t.tap(find.text('Gửi duyệt'));
    await t.pumpAndSettle();
    expect(repo.submitCalls, isEmpty);
    expect(c.errors, {'instructions.5.description': 'Nhập mô tả bước'});
    // Đã cuộn: dòng lỗi nằm trong vùng nhìn thấy
    expect(find.text('Nhập mô tả bước').hitTestable(), findsOneWidget);
  });
}
