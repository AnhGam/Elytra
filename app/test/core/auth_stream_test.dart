import 'dart:async';

import 'package:elytra/core/auth_stream.dart';
import 'package:elytra/core/router.dart';
import 'package:elytra/features/admin/admin_gate.dart';
import 'package:elytra/features/community/community_models.dart';
import 'package:elytra/features/community/my_recipes_store.dart';
import 'package:elytra/features/recipes/recipe_catalog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthChangeEvent, AuthRetryableFetchException, AuthState, Session, User;

import '../helpers/fake_community_repository.dart';
import '../helpers/fake_recipe_repository.dart';

Session _session(String uid) => Session(
      accessToken: 'a',
      tokenType: 'bearer',
      user: User(id: uid, appMetadata: const {}, userMetadata: const {}, aud: '', createdAt: ''),
    );

AuthState _in(String uid) => AuthState(AuthChangeEvent.signedIn, _session(uid));

/// Lỗi gotrue đẩy vào stream khi làm mới phiên lúc mất DNS
final _refreshError = AuthRetryableFetchException(message: 'Failed host lookup');

void main() {
  late StreamController<AuthState> events;
  setUp(() => events = StreamController<AuthState>.broadcast());
  tearDown(() => events.close());

  Future<void> flush() => pumpEventQueue();

  test('AS1 withoutAuthErrors: bỏ lỗi, sự kiện trước và sau vẫn tới (không uncaught)', () async {
    final got = <AuthChangeEvent>[];
    // Không có onError: nếu lỗi lọt qua thì test hỏng vì uncaught
    final sub = withoutAuthErrors(events.stream).listen((s) => got.add(s.event));
    events.add(_in('u1'));
    events.addError(_refreshError);
    events.add(AuthState(AuthChangeEvent.tokenRefreshed, _session('u1')));
    await flush();
    expect(got, [AuthChangeEvent.signedIn, AuthChangeEvent.tokenRefreshed]);
    await sub.cancel();
  });

  test('AS2 AuthNotifier: lỗi làm mới giữa các sự kiện không đổi đăng nhập, không báo router',
      () async {
    var session = true;
    final auth = AuthNotifier(events: withoutAuthErrors(events.stream), hasSession: () => session);
    addTearDown(auth.dispose);
    var notified = 0;
    auth.addListener(() => notified++);

    events.add(_in('u1'));
    events.addError(_refreshError);
    events.addError(_refreshError);
    await flush();
    expect(auth.isLoggedIn, isTrue);
    expect(notified, 0);

    // Sự kiện thật sau lỗi vẫn được xử lý
    session = false;
    events.add(const AuthState(AuthChangeEvent.signedOut, null));
    await flush();
    expect(auth.isLoggedIn, isFalse);
    expect(notified, 1);
  });

  test('AS3 AdminGate + store: lỗi làm mới không xoá cache; đăng xuất sau đó vẫn xoá', () async {
    final community = FakeCommunityRepository()
      ..mine = [MyRecipe(id: 'm1', title: 'Món', status: RecipeStatus.pending)];
    var checks = 0;
    final gate = AdminGate(
      check: () async {
        checks++;
        return true;
      },
      countPending: () async => 2,
      userIdChanges: userIdsOf(events.stream),
    );
    final mine = MyRecipesStore(repo: community, userIdChanges: userIdsOf(events.stream));
    final catalog = RecipeCatalog(repo: FakeRecipeRepository(), userIdChanges: userIdsOf(events.stream));
    addTearDown(() {
      gate.dispose();
      mine.dispose();
      catalog.dispose();
    });

    events.add(_in('u1'));
    await flush();
    await mine.ensureLoaded();
    await catalog.ensureLoaded();
    expect(gate.isAdmin, isTrue);
    expect(gate.pendingCount, 2);
    expect(mine.ids, {'m1'});
    final catalogStatus = catalog.status;

    var gateNotified = 0;
    gate.addListener(() => gateNotified++);
    events.addError(_refreshError);
    await flush();
    expect(gate.isAdmin, isTrue);
    expect(gate.pendingCount, 2);
    expect(gateNotified, 0);
    expect(checks, 1);
    expect(mine.status, MyRecipesStatus.ready);
    expect(mine.ids, {'m1'});
    expect(catalog.status, catalogStatus);

    events.add(const AuthState(AuthChangeEvent.signedOut, null));
    await flush();
    expect(gate.status, AdminStatus.notAdmin);
    expect(mine.status, MyRecipesStatus.idle);
    expect(mine.ids, isEmpty);
  });
}
