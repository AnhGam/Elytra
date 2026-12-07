import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:elytra/core/greeting.dart';
import 'package:elytra/core/theme.dart';
import 'package:elytra/features/admin/admin_gate.dart';
import 'package:elytra/features/auth/auth_repository.dart';
import 'package:elytra/features/community/my_recipes_store.dart';
import 'package:elytra/features/favorites/favorites_scope.dart';
import 'package:elytra/features/favorites/favorites_store.dart';
import 'package:elytra/features/meal_logs/diary_scope.dart';
import 'package:elytra/features/profile/profile_repository.dart';
import 'package:elytra/features/profile/widgets/body_stats_card.dart';
import 'package:elytra/features/profile/widgets/edit_name_sheet.dart';
import 'package:elytra/features/profile/widgets/profile_header.dart';
import 'package:elytra/features/profile/widgets/settings_row.dart';
import 'package:elytra/features/recipes/recipe_catalog.dart';
import 'package:elytra/features/recipes/widgets/allergen_sheet.dart';

/// Tab Cá nhân (ca-nhan-01, 02, 06, 07): hồ sơ, thể trạng, ăn uống, cộng đồng,
/// quản trị (chỉ admin), tài khoản. Đọc dữ liệu qua catalog, các store và repo.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, this.signOut, this.email, this.repo});

  /// Mặc định `authRepo.signOut` (tiêm vào để test).
  final Future<void> Function()? signOut;

  /// Mặc định email của phiên hiện tại (tiêm vào để test, tránh chạm Supabase).
  final String? Function()? email;

  /// Mặc định [profileRepo].
  final ProfileRepository? repo;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _signingOut = false;

  /// Giá trị Ăn chay vừa bấm, hiện ngay trong lúc chờ ghi / chờ tải lại hồ sơ.
  bool? _vegetarian;
  bool _savingVegetarian = false;

  ProfileRepository get _repo => widget.repo ?? profileRepo;

  GoRouter? _router;
  bool _shown = true;

  @override
  void initState() {
    super.initState();
    // Tải nền hồ sơ, badge Món của tôi, số món chờ duyệt; không chờ, lỗi thì ẩn badge
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      RecipeScope.maybeOf(context)?.ensureLoaded();
      MyRecipesScope.maybeOf(context)?.ensureLoaded().catchError((Object _) {});
      FavoritesScope.maybeOf(context)?.ensureLoaded().catchError((Object _) {});
      final gate = AdminScope.maybeOf(context);
      // Lần kiểm quyền trước lỗi (mất mạng) thì kiểm lại luôn
      if (gate != null && (gate.isAdmin || gate.failed)) gate.refresh();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final r = GoRouter.maybeOf(context);
    if (!identical(r, _router)) {
      _router?.routerDelegate.removeListener(_onRouteChanged);
      _router = r;
      r?.routerDelegate.addListener(_onRouteChanged);
    }
  }

  /// Màn Cá nhân hiện lại (đổi tab sang, hoặc quay về từ màn đẩy lên trên):
  /// đếm lại số món chờ duyệt cho badge Quản trị.
  void _onRouteChanged() {
    final r = _router;
    if (r == null || !mounted) return;
    // `push` không đổi uri, nên đọc màn trên cùng. Trang lỗi của go_router
    // (đường không tồn tại) có cấu hình rỗng.
    final c = r.routerDelegate.currentConfiguration;
    final shown = c.isNotEmpty && c.last.matchedLocation == '/profile';
    if (shown && !_shown) {
      context.getInheritedWidgetOfExactType<AdminScope>()?.notifier?.refreshPendingCount();
    }
    _shown = shown;
  }

  @override
  void dispose() {
    _router?.routerDelegate.removeListener(_onRouteChanged);
    super.dispose();
  }

  Future<void> _onSignOut() async {
    setState(() => _signingOut = true);
    try {
      // Gửi hết các lệnh xoá đang chờ Hoàn tác trước khi mất phiên
      await DiaryScope.of(context).flushPendingDeletes();
      await (widget.signOut ?? authRepo.signOut)();
      // Router thấy mất phiên → tự đưa về /welcome
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không đăng xuất được. Thử lại sau.')),
      );
    } finally {
      if (mounted) setState(() => _signingOut = false);
    }
  }

  /// Ghi ngay (optimistic); lỗi thì trả switch về giá trị cũ. Đang ghi thì bỏ qua.
  Future<void> _setVegetarian(RecipeCatalog catalog, bool on) async {
    if (_savingVegetarian) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _vegetarian = on;
      _savingVegetarian = true;
    });
    try {
      await _repo.setVegetarian(on);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _vegetarian = null;
        _savingVegetarian = false;
      });
      messenger.showSnackBar(
        const SnackBar(content: Text('Chưa lưu được, thử lại')),
      );
      return;
    }
    if (mounted) setState(() => _savingVegetarian = false);
    // Tải lại hồ sơ chạy nền; xong thì bỏ giá trị tạm. Lỗi thì giữ giá trị vừa ghi.
    catalog.refreshProfile().then((_) {
      if (mounted && !_savingVegetarian) setState(() => _vegetarian = null);
    }).catchError((Object _) {});
  }

  @override
  Widget build(BuildContext context) {
    final catalog = RecipeScope.of(context);
    final loading = catalog.status == CatalogStatus.idle ||
        catalog.status == CatalogStatus.loading;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _TitleBar(),
            Expanded(
              child: loading ? const _ProfileSkeleton() : _content(catalog),
            ),
          ],
        ),
      ),
    );
  }

  Widget _content(RecipeCatalog catalog) {
    final profile = catalog.profile;
    final failed = catalog.status == CatalogStatus.error;
    final email = (widget.email ?? () => authRepo.currentEmail)();
    final name = displayName(profile?.fullName);
    final gate = AdminScope.maybeOf(context);
    final isAdmin = gate?.isAdmin ?? false;
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      children: [
        ProfileHeader(
          name: name,
          email: email,
          isAdmin: isAdmin,
          // Chưa tải được hồ sơ thì không biết tên hiện tại → chưa cho sửa
          onEditName: failed
              ? null
              : () => showEditNameSheet(context, current: name, repo: _repo),
        ),
        const SizedBox(height: 16),
        // Mất mạng mà còn hồ sơ lưu trên máy thì vẫn hiện số
        if (profile == null)
          _BodyLoadError(
            onRetry: () => catalog.refresh().catchError((Object _) {}),
          )
        else
          BodyStatsCard(
            profile: profile,
            onEdit: () => context.push('/profile/body'),
          ),
        const SettingsSectionLabel('Ăn uống'),
        SettingsGroup(children: [
          SettingsRow(
            icon: Icons.warning_amber_rounded,
            title: 'Dị ứng',
            subtitle: 'Cảnh báo khi món có chất này',
            value: _allergenValue(catalog, failed),
            onTap: () => showAllergenSheet(context),
          ),
          SettingsRow(
            icon: Icons.eco,
            title: 'Ăn chay',
            subtitle: 'Trợ lý AI chỉ gợi ý món chay',
            trailing: Switch(
              value: _vegetarian ?? profile?.vegetarian ?? false,
              thumbIcon: WidgetStateProperty.resolveWith(
                (s) => s.contains(WidgetState.selected)
                    ? const Icon(Icons.check, color: AppColors.primaryDark)
                    : null,
              ),
              activeTrackColor: AppColors.primaryDark,
              // Chưa tải được hồ sơ thì không biết giá trị hiện tại → khoá
              onChanged: profile == null || failed
                  ? null
                  : (v) => _setVegetarian(catalog, v),
            ),
          ),
        ]),
        const SettingsSectionLabel('Cộng đồng'),
        SettingsGroup(children: [
          _myRecipesRow(),
          _favoritesRow(),
        ]),
        if (isAdmin) ...[
          const SettingsSectionLabel('Quản trị'),
          SettingsGroup(children: [
            SettingsRow(
              icon: Icons.verified_user,
              title: 'Quản trị nội dung',
              subtitle: 'Duyệt món, quản lý nguyên liệu',
              badge: gate?.pendingCount,
              onTap: () => context.push('/admin'),
            ),
          ]),
        ],
        const SettingsSectionLabel('Tài khoản'),
        SettingsGroup(children: [
          SettingsRow(
            icon: Icons.vpn_key_outlined,
            title: 'Đổi mật khẩu',
            onTap: () => context.push('/profile/password'),
          ),
          SettingsRow(
            icon: Icons.logout,
            title: 'Đăng xuất',
            danger: true,
            onTap: _signingOut ? null : _onSignOut,
          ),
        ]),
        const SizedBox(height: 16),
        const Text(
          'Elytra 1.0.0 · Dữ liệu: Bảng thành phần thực phẩm Việt Nam 2017',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, height: 18 / 13, color: AppColors.textMuted),
        ),
      ],
    );
  }

  /// "Trứng, Hải sản" / "Chưa chọn"; chưa tải được thì để trống.
  String? _allergenValue(RecipeCatalog catalog, bool failed) {
    if (failed) return null;
    final ids = catalog.userAllergenIds;
    final names = [
      for (final a in catalog.allergens)
        if (ids.contains(a.id)) a.nameVi,
    ];
    return names.isEmpty ? 'Chưa chọn' : names.join(', ');
  }

  Widget _myRecipesRow() {
    final store = MyRecipesScope.maybeOf(context);
    String? subtitle;
    int? badge;
    if (store != null && store.status == MyRecipesStatus.ready) {
      final p = store.pendingCount;
      final r = store.rejectedCount;
      final parts = [
        if (p > 0) '$p chờ duyệt',
        if (r > 0) '$r bị từ chối',
      ];
      subtitle = parts.isNotEmpty
          ? parts.join(' · ')
          : store.items.isEmpty
              ? 'Chia sẻ công thức của bạn'
              : '${store.items.length} món đã đăng';
      badge = p + r;
    }
    return SettingsRow(
      icon: Icons.restaurant,
      title: 'Món của tôi',
      subtitle: subtitle,
      badge: badge,
      onTap: () => context.push('/my-recipes'),
    );
  }

  Widget _favoritesRow() {
    final favs = FavoritesScope.maybeOf(context);
    final ready = favs != null && favs.status == FavoritesStatus.ready;
    return SettingsRow(
      icon: Icons.favorite,
      title: 'Món yêu thích',
      value: ready ? '${favs.count} món' : null,
      onTap: () => context.go('/recipes?view=favorites'),
    );
  }
}

/// Thanh tiêu đề "Cá nhân" nền trắng, kẻ dưới.
class _TitleBar extends StatelessWidget {
  const _TitleBar();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.outline)),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(24, 12, 24, 16),
        child: Text(
          'Cá nhân',
          style: TextStyle(
            fontSize: 26,
            height: 34 / 26,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}

/// Thẻ lỗi tải thể trạng (ca-nhan-07); các mục khác vẫn dùng được.
class _BodyLoadError extends StatelessWidget {
  const _BodyLoadError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return ProfileCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: AppColors.background,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.wifi_off, size: 20, color: AppColors.textMuted),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Không tải được thể trạng',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      'Kiểm tra kết nối rồi thử lại. Các mục khác vẫn dùng được.',
                      style: TextStyle(fontSize: 13, color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 48,
            child: OutlinedButton.icon(
              onPressed: onRetry,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primaryDark,
                side: const BorderSide(color: AppColors.outlineStrong),
                shape: const StadiumBorder(),
              ),
              icon: const Icon(Icons.refresh, size: 20),
              label: const Text(
                'Thử lại',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Skeleton tĩnh khi đang tải (ca-nhan-06).
class _ProfileSkeleton extends StatelessWidget {
  const _ProfileSkeleton();

  static Widget _bar(double w, double h, {double r = 8}) => Container(
        width: w,
        height: h,
        decoration: BoxDecoration(
          color: AppColors.outline,
          borderRadius: BorderRadius.circular(r),
        ),
      );

  static Widget _rows() => ProfileCard(
        child: Column(
          children: [
            for (var i = 0; i < 2; i++) ...[
              if (i > 0) const SizedBox(height: 14),
              Row(
                children: [
                  _bar(40, 40, r: 10),
                  const SizedBox(width: 12),
                  _bar(180, 14),
                ],
              ),
            ],
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    return ListView(
      key: const Key('profile-skeleton'),
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      physics: const NeverScrollableScrollPhysics(),
      children: [
        Row(
          children: [
            _bar(64, 64, r: 32),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _bar(140, 20),
                const SizedBox(height: 8),
                _bar(180, 14),
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),
        ProfileCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _bar(160, 18),
              const SizedBox(height: 12),
              _bar(90, 32),
              const SizedBox(height: 12),
              _bar(240, 14),
              const SizedBox(height: 12),
              _bar(200, 14),
              const SizedBox(height: 12),
              _bar(double.infinity, 22),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _rows(),
        const SizedBox(height: 16),
        _rows(),
      ],
    );
  }
}
