import 'package:elytra/core/meal_time.dart';
import 'package:elytra/features/chat/chat_models.dart';
import 'package:elytra/features/chat/widgets/budget_strip.dart';
import 'package:elytra/features/chat/widgets/chat_banners.dart';
import 'package:elytra/features/chat/widgets/message_bubble.dart';
import 'package:elytra/features/chat/widgets/other_recipes.dart';
import 'package:elytra/features/chat/widgets/suggestion_card.dart';
import 'package:elytra/features/chat/widgets/typing_indicator.dart';
import 'package:elytra/features/recipes/widgets/skeletons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child) => MaterialApp(
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

MealBudget _budget(
  BudgetStatus s, {
  double? target = 150,
  double remaining = 300,
}) => MealBudget(
  meal: MealType.dinner,
  status: s,
  targetKcal: target,
  baseKcal: 600,
  remainingKcal: remaining,
  dailyKcal: 1968,
);

const _r = SuggestedRecipe(
  id: 'a',
  title: 'phở bò tái',
  servings: 2,
  prepMinutes: 10,
  cookMinutes: 20,
  kcal: 332.4,
  proteinG: 31.2,
  carbsG: 41,
  fatG: 5,
);

void main() {
  test('lockRemainingLabel: phút làm tròn lên, dưới 1 phút theo giây', () {
    expect(
      lockRemainingLabel(const Duration(minutes: 11, seconds: 10)),
      'còn 12 phút',
    );
    expect(lockRemainingLabel(const Duration(seconds: 60)), 'còn 1 phút');
    expect(lockRemainingLabel(const Duration(seconds: 45)), 'còn 45 giây');
    expect(clockLabel(DateTime.utc(2026, 12, 4, 9, 5)), '09:05');
  });

  test('unlockClockLabel: giờ mở khoá làm tròn lên phút (không báo sớm hơn lúc mở)', () {
    expect(unlockClockLabel(DateTime.utc(2026, 12, 4, 9, 5)), '09:05');
    expect(unlockClockLabel(DateTime.utc(2026, 12, 4, 9, 5, 1)), '09:06');
    expect(unlockClockLabel(DateTime.utc(2026, 12, 4, 9, 5, 0, 1)), '09:06');
    expect(unlockClockLabel(DateTime.utc(2026, 12, 4, 23, 59, 30)), '00:00');
  });

  group('BudgetStrip', () {
    Future<void> pump(WidgetTester t, Widget w) => t.pumpWidget(_wrap(w));

    testWidgets('nhắc capped và đạt mục tiêu', (t) async {
      await pump(
        t,
        BudgetStrip(
          meal: MealType.dinner,
          budget: _budget(BudgetStatus.capped),
          loading: false,
        ),
      );
      expect(find.textContaining('Bữa tối · khoảng 150 kcal'), findsOneWidget);
      expect(
        find.textContaining('không dồn hết phần calo bữa trước ăn thiếu'),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
      await pump(
        t,
        BudgetStrip(
          meal: MealType.dinner,
          budget: _budget(
            BudgetStatus.goalReached,
            target: null,
            remaining: 118,
          ),
          loading: false,
        ),
      );
      expect(find.textContaining('Đã gần đủ calo hôm nay'), findsOneWidget);
      expect(find.textContaining('còn 118 kcal'), findsOneWidget);
    });

    testWidgets(
      'đã ghi ưu tiên hơn ngân sách; đang tải là khối tĩnh; lỗi thì ẩn',
      (t) async {
        await pump(
          t,
          BudgetStrip(
            meal: MealType.dinner,
            budget: _budget(BudgetStatus.ok),
            loading: false,
            loggedKcal: 510.6,
            loggedRemaining: 1305,
          ),
        );
        expect(
          find.textContaining('Bữa tối · đã ghi 511 kcal'),
          findsOneWidget,
        );
        expect(find.textContaining('còn 1.305 kcal hôm nay'), findsOneWidget);
        await pump(
          t,
          const BudgetStrip(meal: MealType.dinner, budget: null, loading: true),
        );
        expect(find.byType(SkeletonBox), findsOneWidget);
        await pump(
          t,
          const BudgetStrip(
            meal: MealType.dinner,
            budget: null,
            loading: false,
          ),
        );
        expect(find.byIcon(Icons.local_fire_department_outlined), findsNothing);
      },
    );
  });

  testWidgets(
    'TypingIndicator animate false: pumpAndSettle không treo; slow có chữ',
    (t) async {
      await t.pumpWidget(
        _wrap(const TypingIndicator(animate: false, slow: true)),
      );
      await t.pumpAndSettle();
      expect(find.text('Elytra vẫn đang tìm món phù hợp…'), findsOneWidget);
    },
  );

  testWidgets('UserBubble lỗi không có onRetry thì ẩn Gửi lại', (t) async {
    await t.pumpWidget(_wrap(const UserBubble(text: 'Món nước', failed: true)));
    expect(find.text('Chưa gửi được.'), findsOneWidget);
    expect(find.text('Gửi lại'), findsNothing);
  });

  testWidgets('MarkdownLiteText: bullet và số giữ marker', (t) async {
    await t.pumpWidget(_wrap(const MarkdownLiteText('Mở đầu\n* Một\n2. Hai')));
    expect(find.text('• '), findsOneWidget);
    expect(find.text('2. '), findsOneWidget);
  });

  testWidgets(
    'SuggestionCard thẻ khôi phục: không nhãn, không lý do; chừa ô tim',
    (t) async {
      await t.pumpWidget(_wrap(const SuggestionCard(r: _r, showPick: false)));
      expect(find.text('Elytra chọn'), findsNothing);
      expect(find.text('Phở bò tái'), findsOneWidget);
      expect(find.text('332 kcal / phần'), findsOneWidget);
      expect(find.text('P 31,2 g'), findsOneWidget);
      await t.pumpWidget(
        _wrap(
          const SuggestionCard(
            r: _r,
            showPick: true,
            favorite: Icon(Icons.favorite_border),
          ),
        ),
      );
      expect(find.text('Elytra chọn'), findsOneWidget);
      expect(find.byIcon(Icons.favorite_border), findsOneWidget);
    },
  );

  testWidgets('OtherRecipeRow: số gọn và ô tim 48', (t) async {
    await t.pumpWidget(_wrap(const OtherRecipeRow(r: _r)));
    expect(find.text('332 kcal · P 31 g · C 41 g · F 5 g'), findsOneWidget);
    expect(find.byIcon(Icons.restaurant_menu), findsOneWidget);
  });
}
