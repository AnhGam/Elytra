import 'dart:async';

import 'package:elytra/features/admin/admin_gate.dart';
import 'package:elytra/features/admin/admin_models.dart';
import 'package:elytra/features/admin/widgets/ai_review_panel.dart';
import 'package:elytra/features/community/community_errors.dart';
import 'package:elytra/features/community/my_recipes_store.dart';
import 'package:elytra/features/recipes/recipe_catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/community_fixtures.dart';
import '../helpers/fake_admin_repository.dart';
import '../helpers/fake_community_repository.dart';
import '../helpers/fake_recipe_repository.dart';
import '../helpers/test_app.dart';

final _ai = AiReview.fromJson({
  'reviewed_at': '2026-12-03T03:42:00Z', // 10:42 giờ VN
  'is_dish': 0.976,
  'category': {'suggested': 'mon_xao', 'probability': 0.82, 'matches_submitted': false},
  'kcal_plausibility': {'level': 3},
  'allergens': {'egg': 0.98, 'seafood': 0.91, 'soy': 0.1, 'xyz': 0.99},
  'warnings': ['Danh mục có thể là "mon_xao" thay vì "mon_man"'],
})!;

void main() {
  group('panel (chỉ trình bày)', () {
    Future<void> panel(WidgetTester t, AiPanelState state, {AiReview? review}) async {
      await t.pumpWidget(MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: AiReviewPanel(
              state: state,
              review: review,
              submittedCategory: 'mon_man',
              onRequest: () {},
              taggedAllergenIds: const {2},
              allergenNames: const {1: 'Hải sản', 2: 'Trứng'},
              now: DateTime.utc(2026, 12, 3, 15),
            ),
          ),
        ),
      ));
    }

    testWidgets('A2 done: % món ăn, danh mục gợi ý, 5 nấc, dị ứng, cảnh báo, "Chỉ để tham khảo"',
        (t) async {
      await panel(t, AiPanelState.done, review: _ai);
      expect(find.text('Chỉ để tham khảo'), findsOneWidget);
      expect(find.text('98 %'), findsOneWidget);
      expect(find.text('Có thể là Món xào (82 %)'), findsOneWidget);
      expect(find.text('Cao'), findsOneWidget);
      expect(find.byKey(const Key('kcal-level-on')), findsOneWidget);
      expect(find.text('Hải sản · chưa gắn\nTrứng · đã gắn'), findsOneWidget);
      // Mã danh mục trong cảnh báo đổi sang tên
      expect(find.text('Danh mục có thể là "Món xào" thay vì "Món mặn"'), findsOneWidget);
      expect(find.textContaining('Chấm lúc 10:42.'), findsOneWidget);
      expect(find.text('Chấm lại'), findsOneWidget);
    });

    testWidgets('A2c ở 360: nhãn mức calo 1 dòng mọi nấc, thanh co lại, không tràn', (t) async {
      t.view.physicalSize = const Size(360, 1200);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      for (var level = 0; level < 5; level++) {
        final ai = AiReview.fromJson({
          'reviewed_at': '2026-12-03T03:42:00Z',
          'is_dish': 0.9,
          'kcal_plausibility': {'level': level},
          'warnings': <String>[],
        })!;
        await t.pumpWidget(MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: AiReviewPanel(
                state: AiPanelState.done,
                review: ai,
                submittedCategory: 'mon_man',
                onRequest: () {},
                taggedAllergenIds: const {},
                allergenNames: const {},
                now: DateTime.utc(2026, 12, 3, 15),
              ),
            ),
          ),
        ));
        final label = find.byKey(const Key('kcal-level-label'));
        expect(t.widget<Text>(label).maxLines, 1);
        // Một dòng: cao không quá 1 dòng chữ 15
        expect(t.getSize(label).height, lessThan(15 * 2));
        // Nấc 16 + khoảng cách 4
        expect(t.getSize(find.byKey(const Key('kcal-level-on'))).width, lessThanOrEqualTo(20));
        expect(t.takeException(), isNull);
      }
    });

    testWidgets('A2b danh mục khớp: không gợi ý danh mục khác; thiếu khoá thì bỏ dòng', (t) async {
      await panel(t, AiPanelState.done,
          review: AiReview.fromJson({
            'category': {'suggested': 'mon_man', 'matches_submitted': true},
            'kcal_plausibility': {'level': 'x'},
            'warnings': 'không phải danh sách',
          }));
      expect(find.textContaining('Có thể là'), findsNothing);
      expect(find.text('Khớp Món mặn'), findsOneWidget);
      expect(find.text('Là món ăn'), findsNothing);
      expect(find.text('Calo / phần'), findsNothing);
      expect(find.text('Chỉ để tham khảo'), findsOneWidget);
    });

    testWidgets('A3 loading có vòng quay, không có nút', (t) async {
      await panel(t, AiPanelState.loading);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('AI đang chấm… thường mất 3–8 giây'), findsOneWidget);
      expect(find.byType(TextButton), findsNothing);
    });

    testWidgets('idle: nút "Nhờ AI chấm"; failed: câu bận + Thử lại', (t) async {
      await panel(t, AiPanelState.idle);
      expect(find.text('Nhờ AI chấm'), findsOneWidget);
      await panel(t, AiPanelState.failed);
      expect(find.textContaining('AI đang bận, vui lòng duyệt thủ công'), findsOneWidget);
      expect(find.text('Thử lại'), findsOneWidget);
    });
  });

  group('trong màn chi tiết', () {
    late FakeAdminRepository admin;
    late AdminGate gate;
    late RecipeCatalog catalog;
    late MyRecipesStore mine;

    setUp(() {
      admin = FakeAdminRepository()
        ..pendingRows = [
          // Chưa chấm
          {...pendingRows.first, 'ai_review': null, 'total_count': 1},
        ]
        ..details['p1'] = ReviewDetail.fromRow({...reviewDetailRow, 'ai_review': null});
      gate = AdminGate(check: () async => true);
      catalog = RecipeCatalog(repo: FakeRecipeRepository());
      mine = MyRecipesStore(repo: FakeCommunityRepository());
    });

    tearDown(() {
      gate.dispose();
      catalog.dispose();
      mine.dispose();
    });

    Future<void> pumpDetail(WidgetTester t) async {
      t.view.physicalSize = const Size(390, 2400);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await gate.refresh();
      await pumpTestApp(t,
          auth: FakeAuth(isLoggedIn: true),
          catalog: catalog,
          admin: gate,
          adminRepository: admin,
          myRecipes: mine,
          initialLocation: '/admin');
      await t.pumpAndSettle();
      await t.tap(find.text('Gà xào sả'));
      await t.pumpAndSettle();
    }

    testWidgets('A0 chỉ gọi AI khi bấm; nút khoá khi đang chấm; quay về thì chip hàng chờ đổi',
        (t) async {
      await pumpDetail(t);
      expect(admin.aiCalls, isEmpty);
      expect(find.text('Nhờ AI chấm'), findsOneWidget);
      expect(find.text('AI: 1 cảnh báo'), findsNothing);

      admin.aiGate = Completer();
      admin.aiResult = _ai;
      await t.tap(find.text('Nhờ AI chấm'));
      await t.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Nhờ AI chấm'), findsNothing);
      // Duyệt / Từ chối vẫn dùng được khi AI đang chấm
      expect(t.widget<FilledButton>(find.widgetWithText(FilledButton, 'Duyệt')).onPressed,
          isNotNull);
      admin.aiGate!.complete();
      await t.pumpAndSettle();
      expect(admin.aiCalls, ['p1']);
      expect(find.text('98 %'), findsOneWidget);

      await t.tap(find.byTooltip('Quay lại'));
      await t.pumpAndSettle();
      expect(find.text('AI: 1 cảnh báo'), findsOneWidget);
    });

    testWidgets('A1 ai_review null → "AI đang bận…", Duyệt vẫn bật; Thử lại gọi lại', (t) async {
      await pumpDetail(t);
      admin.aiResult = null;
      await t.tap(find.text('Nhờ AI chấm'));
      await t.pumpAndSettle();
      expect(find.textContaining('AI đang bận, vui lòng duyệt thủ công'), findsOneWidget);
      expect(t.widget<FilledButton>(find.widgetWithText(FilledButton, 'Duyệt')).onPressed,
          isNotNull);
      admin.aiResult = _ai;
      await t.tap(find.text('Thử lại'));
      await t.pumpAndSettle();
      expect(admin.aiCalls, ['p1', 'p1']);
      expect(find.text('98 %'), findsOneWidget);
    });

    testWidgets('A1b lỗi mạng → trạng thái Lỗi', (t) async {
      await pumpDetail(t);
      admin.failOnce['aiReview'] = const NetworkFailure();
      await t.tap(find.text('Nhờ AI chấm'));
      await t.pumpAndSettle();
      expect(find.textContaining('AI đang bận'), findsOneWidget);
    });

    testWidgets('A4 409 → như RECIPE_NOT_PENDING: snackbar, về hàng chờ, bỏ món', (t) async {
      await pumpDetail(t);
      admin.failOnce['aiReview'] = const RecipeNotPending();
      await t.tap(find.text('Nhờ AI chấm'));
      await t.pumpAndSettle();
      expect(find.text('Món đã được xử lý'), findsOneWidget);
      expect(find.text('Quản trị nội dung'), findsOneWidget);
      expect(find.text('Gà xào sả'), findsNothing);
    });

    testWidgets('A5 món đã có ai_review: mở ở Đã chấm, có "Chấm lại", không tự gọi AI',
        (t) async {
      admin.details['p1'] = ReviewDetail.fromRow(reviewDetailRow);
      await pumpDetail(t);
      expect(find.text('97 %'), findsOneWidget);
      expect(find.text('Chấm lại'), findsOneWidget);
      expect(admin.aiCalls, isEmpty);
    });

    testWidgets('A6 RECIPE_CHANGED đưa khối AI về Chưa chấm', (t) async {
      admin.details['p1'] = ReviewDetail.fromRow(reviewDetailRow);
      await pumpDetail(t);
      expect(find.text('Chấm lại'), findsOneWidget);
      admin.failOnce['review'] = const RecipeChanged();
      admin.details['p1'] = ReviewDetail.fromRow(
          {...reviewDetailRow, 'ai_review': null, 'submitted_at': '2026-12-02T00:00:00Z'});
      await t.tap(find.widgetWithText(FilledButton, 'Duyệt'));
      await t.pumpAndSettle();
      await t.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Duyệt')));
      await t.pumpAndSettle();
      expect(find.text('Nhờ AI chấm'), findsOneWidget);
      expect(find.text('Chấm lại'), findsNothing);
    });
  });
}
