import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:elytra/core/app_shell.dart';
import 'package:elytra/core/edit_window.dart';
import 'package:elytra/core/meal_time.dart';
import 'package:elytra/core/pending_onboarding.dart';
import 'package:elytra/core/auth_stream.dart';
import 'package:elytra/features/admin/admin_gate.dart';
import 'package:elytra/features/admin/admin_models.dart';
import 'package:elytra/features/admin/admin_repository.dart';
import 'package:elytra/features/admin/admin_screen.dart';
import 'package:elytra/features/admin/ingredient_form_screen.dart';
import 'package:elytra/features/admin/review_detail_screen.dart';
import 'package:elytra/features/auth/login_screen.dart';
import 'package:elytra/features/auth/profile_gate.dart';
import 'package:elytra/features/auth/register_screen.dart';
import 'package:elytra/features/auth/reset_password_screen.dart';
import 'package:elytra/features/chat/chat_screen.dart';
import 'package:elytra/features/community/community_models.dart';
import 'package:elytra/features/community/community_repository.dart';
import 'package:elytra/features/community/my_recipes_screen.dart';
import 'package:elytra/features/community/submit_recipe_screen.dart';
import 'package:elytra/features/diary/diary_screen.dart';
import 'package:elytra/features/home/dashboard_screen.dart';
import 'package:elytra/features/meal_logs/log_meal_screen.dart';
import 'package:elytra/features/nutrition/result_screen.dart';
import 'package:elytra/features/onboarding/body_info.dart';
import 'package:elytra/features/onboarding/body_info_screen.dart';
import 'package:elytra/features/onboarding/welcome_screen.dart';
import 'package:elytra/features/profile/change_password_screen.dart';
import 'package:elytra/features/profile/profile_repository.dart';
import 'package:elytra/features/profile/edit_body_screen.dart';
import 'package:elytra/features/profile/profile_screen.dart';
import 'package:elytra/features/recipes/recipe.dart';
import 'package:elytra/features/recipes/recipe_detail_screen.dart';
import 'package:elytra/features/recipes/recipe_search_screen.dart';
import 'package:elytra/main.dart';

/// Trạng thái đăng nhập mà router cần; tách ra để widget test dùng bản giả
abstract class AuthGate implements Listenable {
  bool get isLoggedIn;
  bool get recovering;
}

/// Lắng nghe auth để go_router tự chạy lại redirect khi đăng nhập/đăng xuất.
///
/// Chỉ báo khi [isLoggedIn] hoặc [recovering] thật sự đổi. Các sự kiện khác
/// (`userUpdated` sau khi đổi mật khẩu / tên, `tokenRefreshed` mỗi giờ…) bị bỏ
/// qua: mỗi lần báo, go_router đọc lại vị trí hiện tại và dựng lại màn vừa
/// `push` (mất State, hoặc dựng lại màn vừa `pop` nếu chưa kịp sang khung hình sau).
class AuthNotifier extends ChangeNotifier implements AuthGate {
  /// [events] mặc định [authEvents] (đã bỏ lỗi); [hasSession] mặc định
  /// đọc `supabase.auth.currentSession` (tiêm để test).
  AuthNotifier({Stream<AuthState>? events, bool Function()? hasSession})
      : _hasSession = hasSession ?? (() => supabase.auth.currentSession != null) {
    _loggedIn = _hasSession();
    _sub = (events ?? authEvents).listen(_onEvent);
  }

  final bool Function() _hasSession;
  late bool _loggedIn;
  late final StreamSubscription<AuthState> _sub;

  /// Bật khi người dùng mở app từ link đặt lại mật khẩu (4.6)
  @override
  bool recovering = false;

  @override
  bool get isLoggedIn => _hasSession();

  void _onEvent(AuthState state) {
    var changed = false;
    if (state.event == AuthChangeEvent.passwordRecovery && !recovering) {
      recovering = true;
      changed = true;
    }
    final loggedIn = _hasSession();
    if (loggedIn != _loggedIn) {
      _loggedIn = loggedIn;
      changed = true;
    }
    if (changed) notifyListeners();
  }

  void finishRecovery() {
    if (!recovering) return;
    recovering = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}

final authNotifier = AuthNotifier();

/// Quyền admin của tài khoản đang đăng nhập; tự kiểm lại khi đổi tài khoản
final adminGate = AdminGate(
  check: adminRepo.isAdmin,
  countPending: () async =>
      (await adminRepo.pending(page: 1, pageSize: 1)).totalCount,
  userIdChanges: authUserIds,
  refreshOnResume: true,
);

/// Đường dẫn thuộc khu Quản trị (`/admin`, `/admin/…`)
bool isAdminLocation(String loc) => loc == '/admin' || loc.startsWith('/admin/');

/// Màn vào được khi chưa đăng nhập: khai báo thể trạng và xem kết quả trước
const publicRoutes = {'/welcome', '/onboarding', '/result', '/register', '/login'};

/// Màn chỉ dành cho người chưa đăng nhập
const guestOnlyRoutes = {'/welcome', '/register', '/login'};

/// Đọc tham số của `/log?meal=…&date=…`. Bữa sai thì lấy theo giờ [now];
/// ngày sai dạng hoặc ngoài cửa sổ 30 ngày thì lấy hôm nay.
({MealType meal, String date}) parseLogParams(Map<String, String> q, DateTime now) {
  final today = isoDate(now);
  final meal = MealType.values.asNameMap()[q['meal']] ?? mealTypeAt(now);
  final d = q['date'];
  final date = d != null && withinEditWindow(d, today) ? d : today;
  return (meal: meal, date: date);
}

/// Đọc bữa của `/chat?meal=…`; sai hoặc thiếu thì lấy theo giờ [now].
MealType parseChatMeal(Map<String, String> q, DateTime now) =>
    MealType.values.asNameMap()[q['meal']] ?? mealTypeAt(now);

/// [homeBuilder], [chatBuilder], [profileBuilder]: widget test thay màn thật (không gọi Supabase).
/// [profileRepo]: repo cho màn Đổi mật khẩu (null = [profileRepo] toàn cục).
/// [communityRepo]: repo cho segment Cộng đồng (null = `communityRepo` toàn cục).
/// [admin] null thì coi như không phải admin (chặn mọi đường `/admin…`).
/// [adminRepository]: repo của màn Quản trị (null = `adminRepo` toàn cục).
GoRouter buildRouter({
  required AuthGate auth,
  AdminGate? admin,
  String initialLocation = '/welcome',
  WidgetBuilder? homeBuilder,
  WidgetBuilder? profileBuilder,
  ProfileRepository? profileRepo,
  CommunityRepository? communityRepo,
  AdminRepository? adminRepository,
  Widget Function(BuildContext context, MealType meal)? chatBuilder,
}) {
  final rootKey = GlobalKey<NavigatorState>();
  final router = GoRouter(
    navigatorKey: rootKey,
    initialLocation: initialLocation,
    // Bản debug in log điều hướng (theo dõi hiện tượng tự về Trang chủ trên máy ảo)
    debugLogDiagnostics: kDebugMode,
    refreshListenable: Listenable.merge([auth, ?admin?.statusListenable]),
    redirect: (context, state) {
      final loggedIn = auth.isLoggedIn;
      final loc = state.matchedLocation;
      // Đang đặt lại mật khẩu: chỉ ở lại màn đặt mật khẩu mới
      if (auth.recovering) {
        return loc == '/reset-password' ? null : '/reset-password';
      }
      if (!loggedIn && !publicRoutes.contains(loc)) return '/welcome';
      if (loggedIn && guestOnlyRoutes.contains(loc)) return '/gate';
      // Muốn đăng ký phải khai báo thể trạng trước (chặn cả back, deep link)
      if (loc == '/register' && pendingBodyInfo.value == null) return '/onboarding';
      // /result cần dữ liệu thể trạng; mất dữ liệu (vd. hot restart) thì khai báo lại
      if (loc == '/result' && state.extra is! BodyInfo) return '/onboarding';
      // Khu Quản trị: quyền thật kiểm trong DB. Đang kiểm (unknown) thì cho qua,
      // màn admin tự chờ gate; biết chắc không phải admin thì về Cá nhân.
      if (isAdminLocation(loc) &&
          (admin == null || admin.status == AdminStatus.notAdmin)) {
        return '/profile';
      }
      return null;
    },
    routes: [
      GoRoute(path: '/welcome', builder: (_, _) => const WelcomeScreen()),
      GoRoute(path: '/onboarding', builder: (_, _) => const BodyInfoScreen()),
      GoRoute(
        path: '/result',
        builder: (_, state) => ResultScreen(input: state.extra as BodyInfo),
      ),
      GoRoute(path: '/register', builder: (_, _) => const RegisterScreen()),
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/reset-password', builder: (_, _) => const ResetPasswordScreen()),
      GoRoute(path: '/gate', builder: (_, _) => const ProfileGate()),
      // Ghi bữa ăn: nằm trên root navigator để che thanh tab
      GoRoute(
        path: '/log',
        parentNavigatorKey: rootKey,
        builder: (_, state) {
          final p = parseLogParams(state.uri.queryParameters, vnNow());
          return LogMealScreen(meal: p.meal, date: p.date);
        },
      ),
      // Chat AI: nằm trên root navigator để che thanh tab
      GoRoute(
        path: '/chat',
        parentNavigatorKey: rootKey,
        builder: (context, state) {
          final meal = parseChatMeal(state.uri.queryParameters, vnNow());
          return chatBuilder?.call(context, meal) ?? ChatScreen(meal: meal);
        },
      ),
      // Đăng / sửa công thức, Món của tôi, Quản trị: trên root navigator, che thanh tab
      GoRoute(
        path: '/community/new',
        parentNavigatorKey: rootKey,
        builder: (_, _) => SubmitRecipeScreen(repo: communityRepo),
      ),
      GoRoute(
        path: '/community/:id/edit',
        parentNavigatorKey: rootKey,
        builder: (_, state) =>
            SubmitRecipeScreen(editId: state.pathParameters['id'], repo: communityRepo),
      ),
      GoRoute(
        path: '/my-recipes',
        parentNavigatorKey: rootKey,
        builder: (_, _) => const MyRecipesScreen(),
      ),
      GoRoute(
        path: '/admin',
        parentNavigatorKey: rootKey,
        builder: (_, _) => AdminScreen(repo: adminRepository),
        routes: [
          GoRoute(
            path: 'review/:id',
            parentNavigatorKey: rootKey,
            builder: (_, state) => ReviewDetailScreen(
              id: state.pathParameters['id']!,
              repo: adminRepository,
              initial: state.extra is PendingRecipe
                  ? state.extra as PendingRecipe
                  : null,
            ),
          ),
          // `new` đứng trước `:id` để không bị hiểu là id
          GoRoute(
            path: 'ingredients/new',
            parentNavigatorKey: rootKey,
            builder: (_, _) => IngredientFormScreen(repo: adminRepository),
          ),
          GoRoute(
            path: 'ingredients/:id',
            parentNavigatorKey: rootKey,
            builder: (_, state) => IngredientFormScreen(
              id: state.pathParameters['id'],
              initial: state.extra is AdminIngredient
                  ? state.extra as AdminIngredient
                  : null,
              repo: adminRepository,
            ),
          ),
        ],
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AppShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/home',
              builder: (context, _) =>
                  homeBuilder?.call(context) ?? const DashboardScreen(),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/diary',
              builder: (_, _) => const DiaryScreen(),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/recipes',
              // `?view=community|favorites` mở sẵn một phân đoạn
              builder: (_, state) => RecipeSearchScreen(
                requestedMode:
                    parseListMode(state.uri.queryParameters['view']),
                communityRepo: communityRepo,
              ),
              routes: [
                // Chi tiết món nằm trên root navigator để che thanh điều hướng
                GoRoute(
                  path: ':id',
                  parentNavigatorKey: rootKey,
                  builder: (_, state) {
                    final extra = state.extra;
                    return RecipeDetailScreen(
                      id: state.pathParameters['id']!,
                      // Mở từ danh sách: hiện ngay phần đầu trong lúc tải chi tiết
                      initial: switch (extra) {
                        Recipe r => r,
                        CommunityRecipe c => c.toRecipe(),
                        _ => null,
                      },
                      authorName:
                          extra is CommunityRecipe ? extra.authorName : null,
                    );
                  },
                ),
              ],
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/profile',
              builder: (context, _) =>
                  profileBuilder?.call(context) ?? const ProfileScreen(),
              routes: [
                GoRoute(
                  path: 'body',
                  parentNavigatorKey: rootKey,
                  builder: (_, _) => const EditBodyScreen(),
                ),
                GoRoute(
                  path: 'password',
                  parentNavigatorKey: rootKey,
                  builder: (_, _) => ChangePasswordScreen(repo: profileRepo),
                ),
              ],
            ),
          ]),
        ],
      ),
    ],
  );
  // Màn admin mở bằng `push` giữ uri ở màn dưới, nên redirect không thấy `/admin…`.
  // Mất quyền (FORBIDDEN giữa chừng, đổi tài khoản) thì tự về Cá nhân.
  if (admin != null) {
    admin.statusListenable.addListener(() {
      if (admin.status != AdminStatus.notAdmin) return;
      final c = router.routerDelegate.currentConfiguration;
      if (c.isNotEmpty && isAdminLocation(c.last.matchedLocation)) router.go('/profile');
    });
  }
  return router;
}

final router = buildRouter(auth: authNotifier, admin: adminGate);
