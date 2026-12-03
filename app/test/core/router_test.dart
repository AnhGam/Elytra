import 'dart:async';

import 'package:elytra/core/meal_time.dart';
import 'package:elytra/core/router.dart';
import 'package:elytra/features/admin/admin_gate.dart';
import 'package:elytra/features/chat/chat_screen.dart';
import 'package:elytra/features/home/dashboard_screen.dart';
import 'package:elytra/features/recipes/recipe_catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_recipe_repository.dart';
import '../helpers/test_app.dart';

void main() {
  testWidgets('chưa đăng nhập vào /recipes → /welcome', (t) async {
    final r = await pumpTestApp(t,
        auth: FakeAuth(isLoggedIn: false),
        catalog: RecipeCatalog(repo: FakeRecipeRepository()));
    await t.pumpAndSettle();
    expect(r.routerDelegate.currentConfiguration.uri.path, '/welcome');
  });

  testWidgets('đã đăng nhập: /home mở trong shell có 4 tab', (t) async {
    await pumpTestApp(t,
        auth: FakeAuth(isLoggedIn: true),
        catalog: RecipeCatalog(repo: FakeRecipeRepository()),
        initialLocation: '/home');
    await t.pumpAndSettle();
    expect(find.text('HOME'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    for (final l in ['Trang chủ', 'Nhật ký', 'Món ăn', 'Cá nhân']) {
      expect(find.text(l), findsOneWidget);
    }
  });

  testWidgets('Back ở tab khác Trang chủ → về Trang chủ', (t) async {
    final r = await pumpTestApp(t,
        auth: FakeAuth(isLoggedIn: true),
        catalog: RecipeCatalog(repo: FakeRecipeRepository()),
        initialLocation: '/diary');
    await t.pumpAndSettle();
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(r.routerDelegate.currentConfiguration.uri.path, '/home');
  });

  testWidgets('/recipes/:id che thanh điều hướng', (t) async {
    await pumpTestApp(t,
        auth: FakeAuth(isLoggedIn: true),
        catalog: RecipeCatalog(repo: FakeRecipeRepository()),
        initialLocation: '/recipes/r1');
    await t.pumpAndSettle();
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('/log che thanh tab', (t) async {
    final r = await pumpTestApp(t,
        auth: FakeAuth(isLoggedIn: true),
        catalog: RecipeCatalog(repo: FakeRecipeRepository()),
        initialLocation: '/home');
    await t.pumpAndSettle();
    r.push('/log?meal=dinner&date=2026-11-11');
    await t.pumpAndSettle();
    expect(find.byType(NavigationBar), findsNothing);
  });

  test('tham số /log sai thì dùng mặc định', () {
    final now = DateTime.utc(2026, 11, 11, 19);
    expect(parseLogParams({'meal': 'brunch', 'date': '2026-12-01'}, now),
        (meal: MealType.dinner, date: '2026-11-11'));
    expect(parseLogParams({'meal': 'lunch', 'date': '2026-10-12'}, now),
        (meal: MealType.lunch, date: '2026-10-12'));
    expect(parseLogParams({'date': '2026-10-11'}, now).date, '2026-11-11');
    expect(parseLogParams({'date': 'abc'}, now).date, '2026-11-11');
  });

  testWidgets('/diary không còn là "Sắp có"', (t) async {
    await pumpTestApp(t,
        auth: FakeAuth(isLoggedIn: true),
        catalog: RecipeCatalog(repo: FakeRecipeRepository()),
        initialLocation: '/diary');
    await t.pumpAndSettle();
    expect(find.text('Sắp có'), findsNothing);
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  test('parseChatMeal: bữa hợp lệ thì dùng, sai/thiếu thì theo giờ', () {
    final now = DateTime.utc(2026, 12, 4, 19);
    expect(parseChatMeal({'meal': 'lunch'}, now), MealType.lunch);
    expect(parseChatMeal({'meal': 'brunch'}, now), MealType.dinner);
    expect(parseChatMeal({}, now), MealType.dinner);
  });

  testWidgets('/chat che thanh tab, nhận bữa từ query', (t) async {
    final r = await pumpTestApp(t,
        auth: FakeAuth(isLoggedIn: true),
        catalog: RecipeCatalog(repo: FakeRecipeRepository()),
        initialLocation: '/recipes');
    await t.pumpAndSettle();
    r.push('/chat?meal=lunch');
    await t.pumpAndSettle();
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('Trợ lý Elytra'), findsOneWidget);
    expect(t.widget<ChatScreen>(find.byType(ChatScreen)).meal, MealType.lunch);
  });

  testWidgets('FAB Tìm món mở /chat thay vì Sắp có', (t) async {
    await pumpTestApp(t,
        auth: FakeAuth(isLoggedIn: true),
        catalog: RecipeCatalog(repo: FakeRecipeRepository()),
        initialLocation: '/recipes');
    await t.pumpAndSettle();
    await t.tap(find.byType(FloatingActionButton));
    await t.pumpAndSettle();
    expect(find.text('Sắp có'), findsNothing);
    expect(find.text('Trợ lý Elytra'), findsOneWidget);
  });

  testWidgets('FAB ở Tìm món sau khi đã mở Dashboard: mở /chat, không trùng Hero', (t) async {
    final r = await pumpTestApp(t,
        auth: FakeAuth(isLoggedIn: true),
        catalog: RecipeCatalog(repo: FakeRecipeRepository()),
        initialLocation: '/home',
        homeBuilder: (_) => const DashboardScreen());
    await t.pumpAndSettle();
    r.go('/recipes');
    await t.pumpAndSettle();
    await t.tap(find.byType(FloatingActionButton));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(find.text('Trợ lý Elytra'), findsOneWidget);
  });
  group('Sprint 7: route mới và chặn /admin', () {
    String path(r) => r.routerDelegate.currentConfiguration.uri.path;

    testWidgets('deep link /admin khi không phải admin → /profile', (t) async {
      final gate = AdminGate(check: () async => false);
      addTearDown(gate.dispose);
      await gate.refresh();
      final r = await pumpTestApp(t,
          auth: FakeAuth(isLoggedIn: true),
          catalog: RecipeCatalog(repo: FakeRecipeRepository()),
          admin: gate,
          initialLocation: '/admin');
      await t.pumpAndSettle();
      expect(path(r), '/profile');
    });

    testWidgets('không có gate → /admin bị chặn', (t) async {
      final r = await pumpTestApp(t,
          auth: FakeAuth(isLoggedIn: true),
          catalog: RecipeCatalog(repo: FakeRecipeRepository()),
          initialLocation: '/admin');
      await t.pumpAndSettle();
      expect(path(r), '/profile');
    });

    testWidgets('gate đang kiểm: ở lại /admin/review/x; biết không phải admin → /profile',
        (t) async {
      final answer = Completer<bool>();
      final gate = AdminGate(check: () => answer.future);
      addTearDown(gate.dispose);
      final pending = gate.refresh();
      final r = await pumpTestApp(t,
          auth: FakeAuth(isLoggedIn: true),
          catalog: RecipeCatalog(repo: FakeRecipeRepository()),
          admin: gate,
          initialLocation: '/admin/review/x');
      await t.pumpAndSettle();
      expect(gate.status, AdminStatus.unknown);
      expect(path(r), '/admin/review/x');
      answer.complete(false);
      await pending;
      await t.pumpAndSettle();
      expect(path(r), '/profile');
    });

    testWidgets('FORBIDDEN giữa chừng ở màn admin mở bằng push → về /profile', (t) async {
      final gate = AdminGate(check: () async => true);
      addTearDown(gate.dispose);
      await gate.refresh();
      final r = await pumpTestApp(t,
          auth: FakeAuth(isLoggedIn: true),
          catalog: RecipeCatalog(repo: FakeRecipeRepository()),
          admin: gate,
          initialLocation: '/profile');
      await t.pumpAndSettle();
      String top() => r.routerDelegate.currentConfiguration.last.matchedLocation;
      unawaited(r.push('/admin'));
      await t.pumpAndSettle();
      unawaited(r.push('/admin/review/x'));
      await t.pumpAndSettle();
      expect(top(), '/admin/review/x');
      gate.markNotAdmin();
      await t.pumpAndSettle();
      expect(top(), '/profile');
      expect(find.byType(NavigationBar), findsOneWidget);
    });

    testWidgets('admin mở được /admin/ingredients/new (không hiểu new là id)',
        (t) async {
      final gate = AdminGate(check: () async => true);
      addTearDown(gate.dispose);
      await gate.refresh();
      final r = await pumpTestApp(t,
          auth: FakeAuth(isLoggedIn: true),
          catalog: RecipeCatalog(repo: FakeRecipeRepository()),
          admin: gate,
          initialLocation: '/admin/ingredients/new');
      await t.pumpAndSettle();
      expect(path(r), '/admin/ingredients/new');
      expect(find.text('Thêm nguyên liệu'), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
    });

    testWidgets('/recipes?view=favorites mở sẵn Yêu thích rồi bỏ query', (t) async {
      final r = await pumpTestApp(t,
          auth: FakeAuth(isLoggedIn: true),
          catalog: RecipeCatalog(repo: FakeRecipeRepository()),
          initialLocation: '/recipes?view=favorites');
      await t.pumpAndSettle();
      expect(find.text('Tìm trong món yêu thích'), findsOneWidget);
      expect(r.routerDelegate.currentConfiguration.uri.toString(), '/recipes');
    });

    testWidgets('/community/new che thanh tab', (t) async {
      final r = await pumpTestApp(t,
          auth: FakeAuth(isLoggedIn: true),
          catalog: RecipeCatalog(repo: FakeRecipeRepository()),
          initialLocation: '/recipes');
      await t.pumpAndSettle();
      r.push('/community/new');
      await t.pumpAndSettle();
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.text('Đóng góp công thức'), findsOneWidget);
    });

    testWidgets('/profile/body và /profile/password che thanh tab', (t) async {
      final r = await pumpTestApp(t,
          auth: FakeAuth(isLoggedIn: true),
          catalog: RecipeCatalog(repo: FakeRecipeRepository()),
          initialLocation: '/profile/body');
      await t.pumpAndSettle();
      expect(find.text('Sửa thể trạng'), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      r.go('/profile/password');
      await t.pumpAndSettle();
      expect(find.widgetWithText(AppBar, 'Đổi mật khẩu'), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
    });
  });
}
