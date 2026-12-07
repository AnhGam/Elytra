import 'package:elytra/features/auth/auth_repository.dart';
import 'package:elytra/features/auth/register_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  test('R1 signUp chặn tên không hợp lệ ở app, không gọi mạng', () {
    expect(() => AuthRepository().signUp('a@b.vn', '12345678', ''), throwsArgumentError);
    expect(() => AuthRepository().signUp('a@b.vn', '12345678', 'A'), throwsArgumentError);
    expect(() => AuthRepository().signUp('a@b.vn', '12345678', 'lan@x.vn'), throwsArgumentError);
  });

  testWidgets('R2 nút Tạo tài khoản chỉ bật khi đã nhập tên hợp lệ', (t) async {
    final r = GoRouter(initialLocation: '/register', routes: [
      GoRoute(path: '/register', builder: (_, _) => const RegisterScreen()),
    ]);
    addTearDown(r.dispose);
    // Màn cao để ListView dựng đủ mọi ô nhập
    t.view.physicalSize = const Size(1080, 4000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp.router(routerConfig: r));

    final fields = find.byType(TextFormField);
    await t.enterText(fields.at(1), 'ban@email.com');
    await t.enterText(fields.at(2), 'matkhau123');
    await t.enterText(fields.at(3), 'matkhau123');
    await t.tap(find.byType(Checkbox));
    await t.pump();

    FilledButton button() => t.widget(find.widgetWithText(FilledButton, 'Tạo tài khoản'));
    expect(button().onPressed, isNull, reason: 'chưa nhập tên');

    await t.enterText(fields.at(0), 'lan@x.vn');
    await t.pump();
    expect(button().onPressed, isNull, reason: 'tên dạng email');
    expect(find.text('Tên không được chứa @'), findsOneWidget);

    await t.enterText(fields.at(0), 'Lan');
    await t.pump();
    expect(button().onPressed, isNotNull);
  });
}
