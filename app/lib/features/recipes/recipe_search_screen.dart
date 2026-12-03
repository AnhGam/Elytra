import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:elytra/core/theme.dart';
import 'package:elytra/features/community/community_repository.dart';
import 'package:elytra/features/community/community_tab.dart';
import 'package:elytra/features/favorites/favorites_scope.dart';
import 'package:elytra/features/favorites/favorites_store.dart';
import 'package:elytra/features/recipes/recipe.dart';
import 'package:elytra/features/recipes/recipe_catalog.dart';
import 'package:elytra/features/recipes/recipe_lookup.dart';
import 'package:elytra/features/recipes/recipe_query.dart';
import 'package:elytra/features/recipes/recipe_search_controller.dart';
import 'package:elytra/features/recipes/recipe_text.dart';
import 'package:elytra/features/recipes/widgets/recipe_card.dart';
import 'package:elytra/features/recipes/widgets/allergen_sheet.dart';
import 'package:elytra/features/recipes/widgets/filter_sheet.dart';
import 'package:elytra/features/recipes/widgets/recipe_chips.dart';
import 'package:elytra/features/recipes/widgets/skeletons.dart';
import 'package:elytra/features/recipes/widgets/sort_sheet.dart';

final _kcal = NumberFormat('#,##0', 'vi');

/// Chế độ danh sách của tab Món ăn (segmented "Tất cả | Cộng đồng | Yêu thích (n)").
enum RecipeListMode { all, community, favorites }

/// Đọc `?view=` của `/recipes`: `community`, `favorites`; còn lại (kể cả thiếu) là null.
RecipeListMode? parseListMode(String? v) => switch (v) {
  'community' => RecipeListMode.community,
  'favorites' => RecipeListMode.favorites,
  _ => null,
};

/// Tab Món ăn: tìm theo tên, lọc nhanh, nhóm món, sắp xếp; chế độ Cộng đồng, Yêu thích
class RecipeSearchScreen extends StatefulWidget {
  const RecipeSearchScreen({super.key, this.requestedMode, this.communityRepo});

  /// Segment cần mở (từ `/recipes?view=`). Áp một lần rồi xoá `?view=` khỏi địa chỉ,
  /// để lần sau mở lại cùng segment vẫn có hiệu lực và đổi tab không bị ép segment.
  final RecipeListMode? requestedMode;

  /// Repo cho segment Cộng đồng (null = `communityRepo` toàn cục).
  final CommunityRepository? communityRepo;

  @override
  State<RecipeSearchScreen> createState() => _RecipeSearchScreenState();
}

class _RecipeSearchScreenState extends State<RecipeSearchScreen> {
  RecipeSearchController? _controller;
  final _text = TextEditingController();
  final _focus = FocusNode();
  Timer? _debounce;
  bool _textEmpty = true;

  RecipeListMode _mode = RecipeListMode.all;
  FavoritesStore? _favs;
  RecipeLookup? _lookup;
  // Kết quả tra món yêu thích theo id; id đã có kết quả thì không tra lại
  final Map<String, LookupResult> _resolved = {};
  final Set<String> _resolving = {};
  // Tất cả và Yêu thích giữ từ khóa riêng; Cộng đồng không có ô tìm
  String _favQuery = '';

  RecipeSearchController get _c => _controller!;
  bool get _isFav => _mode == RecipeListMode.favorites;
  bool get _isCommunity => _mode == RecipeListMode.community;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
    // Khung gợi ý theo chữ trong ô (không chờ debounce) để không nháy khi vừa gõ
    _text.addListener(() {
      final empty = _text.text.isEmpty;
      if (empty != _textEmpty) setState(() => _textEmpty = empty);
    });
    // Tải sau frame đầu: catalog báo thay đổi ngay khi bắt đầu tải, không được gọi trong build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _c.catalog.ensureLoaded();
      // Tải sẵn món yêu thích để tim trên thẻ món hiện đúng
      unawaited(_favs?.ensureLoaded());
    });
    _applyRequestedMode();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller ??= RecipeSearchController(catalog: RecipeScope.of(context));
    _lookup ??= RecipeLookup(catalog: _c.catalog, repo: _c.catalog.repo);
    // Không đăng ký theo dõi qua context: tự nghe store để tra món mới khi ids đổi
    final favs = context
        .getInheritedWidgetOfExactType<FavoritesScope>()
        ?.notifier;
    if (!identical(favs, _favs)) {
      _favs?.removeListener(_onFavoritesChanged);
      _favs = favs?..addListener(_onFavoritesChanged);
    }
  }

  @override
  void dispose() {
    _favs?.removeListener(_onFavoritesChanged);
    _debounce?.cancel();
    _controller?.dispose();
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _applyQuery(String v) {
    if (_isFav) {
      setState(() => _favQuery = v);
    } else if (!_isCommunity) {
      _c.setQuery(v);
    }
  }

  void _onChanged(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () => _applyQuery(v));
  }

  void _setQueryNow(String v) {
    _debounce?.cancel();
    _applyQuery(v);
  }

  void _onSubmitted(String v) {
    _setQueryNow(v);
    // Tìm gần đây chỉ ghi cho chế độ Tất cả
    if (_mode == RecipeListMode.all) _c.submitQuery();
    _focus.unfocus();
  }

  void _setMode(RecipeListMode m) {
    if (m == _mode) return;
    _debounce?.cancel();
    _focus.unfocus();
    final current = _text.text;
    switch (_mode) {
      case RecipeListMode.favorites:
        _favQuery = current;
      case RecipeListMode.all:
        _c.setQuery(current);
      case RecipeListMode.community:
        break;
    }
    _text.text = switch (m) {
      RecipeListMode.favorites => _favQuery,
      RecipeListMode.all => _c.query,
      RecipeListMode.community => '',
    };
    setState(() => _mode = m);
    _resolveMissing();
  }

  /// Áp segment do địa chỉ yêu cầu rồi xoá `?view=` (xem [RecipeSearchScreen.requestedMode]).
  void _applyRequestedMode() {
    final m = widget.requestedMode;
    if (m == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _setMode(m);
      GoRouter.maybeOf(context)?.go('/recipes');
    });
  }

  @override
  void didUpdateWidget(RecipeSearchScreen old) {
    super.didUpdateWidget(old);
    if (widget.requestedMode != old.requestedMode) _applyRequestedMode();
  }

  void _onFavoritesChanged() {
    if (!mounted) return;
    _resolveMissing();
    setState(() {});
  }

  /// Tra các id yêu thích chưa có kết quả (chỉ khi đang ở chế độ Yêu thích).
  void _resolveMissing() {
    final favs = _favs;
    final lookup = _lookup;
    if (!_isFav || favs == null || lookup == null) return;
    if (favs.status != FavoritesStatus.ready) return;
    final missing = [
      for (final id in favs.ids)
        if (!_resolved.containsKey(id) && !_resolving.contains(id)) id,
    ];
    if (missing.isEmpty) return;
    _resolving.addAll(missing);
    unawaited(_resolve(lookup, missing));
  }

  Future<void> _resolve(RecipeLookup lookup, List<String> ids) async {
    Map<String, LookupResult> res;
    try {
      res = await lookup.resolve(ids);
    } catch (_) {
      res = {for (final id in ids) id: const LookupFailed()};
    }
    if (!mounted) return;
    _resolving.removeAll(ids);
    _resolved.addAll(res);
    setState(() {});
    // Vài món lỗi thì bỏ các món đó kèm snackbar; mọi món lỗi thì hiện khung mất mạng.
    // Đã chuyển về Tất cả trong lúc tra thì không báo (danh sách đó không hiện).
    final anyFailed = res.values.any((r) => r is LookupFailed);
    if (_mode == RecipeListMode.favorites &&
        anyFailed &&
        _favoriteRecipes().isNotEmpty) {
      ScaffoldMessenger.maybeOf(context)
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Một số món chưa tải được')),
        );
    }
  }

  /// Món yêu thích đã tra được, theo thứ tự mới thích trước.
  List<Recipe> _favoriteRecipes() => [
    for (final id in _favs?.ids ?? const <String>[])
      if (_resolved[id] case LookupFound(:final recipe)) recipe,
  ];

  void _retryFavorites() {
    _resolved.removeWhere((_, r) => r is LookupFailed);
    final favs = _favs;
    if (favs != null && favs.status != FavoritesStatus.ready) {
      unawaited(favs.ensureLoaded());
    }
    _resolveMissing();
    setState(() {});
  }

  Future<void> _refreshFavorites() async {
    await _favs?.refresh();
    if (!mounted) return;
    _retryFavorites();
  }

  void _clearQuery() {
    _text.clear();
    _setQueryNow('');
  }

  void _useRecent(String q) {
    _text.text = q;
    _setQueryNow(q);
    _focus.unfocus();
  }

  // Chỉ xóa bộ lọc (kể cả nhóm món), giữ từ khóa người dùng đã gõ
  void _clearFilters() => _c.applyFilters(const RecipeFilters());

  void _open(Recipe r) {
    _focus.unfocus();
    _c.recordOpened();
    context.push('/recipes/${r.id}', extra: r);
  }

  Future<void> _refresh() async {
    try {
      await _c.catalog.refresh();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không tải lại được. Kiểm tra mạng.')),
      );
    }
  }

  Future<void> _openFilter() async {
    _focus.unfocus();
    final f = await showFilterSheet(context, controller: _c);
    if (f != null) _c.applyFilters(f);
  }

  Future<void> _openSort() async {
    final s = await showSortSheet(context, _c.sort);
    if (s != null) _c.setSort(s);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _c,
      builder: (context, _) {
        final showSuggestions = !_isFav && _focus.hasFocus && _textEmpty;
        return Scaffold(
          backgroundColor: AppColors.background,
          floatingActionButton: FloatingActionButton(
            onPressed: () => context.push('/chat'),
            // Không dùng Hero: shell giữ cả hai tab có FAB, tag mặc định bị trùng
            heroTag: null,
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            tooltip: 'Trợ lý AI',
            child: const Icon(Icons.auto_awesome),
          ),
          body: Column(
            children: [
              _buildHeader(showSegments: !showSuggestions),
              Expanded(
                child: showSuggestions
                    // Chạm trong vùng gợi ý không làm ô tìm mất focus
                    ? TextFieldTapRegion(child: _buildSuggestions())
                    : _isFav
                    ? _buildFavorites()
                    : _isCommunity
                    ? CommunityList(repo: widget.communityRepo)
                    : _buildBody(),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeader({required bool showSegments}) {
    // Yêu thích ẩn bộ lọc, sắp xếp và chip; Cộng đồng ẩn cả ô tìm (cong-dong-01)
    final showChips = showSegments && !_isFav && !_isCommunity;
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.outline)),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 16, 24, 12),
              child: Text(
                'Món ăn',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            if (!_isCommunity)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
                child: Row(
                  children: [
                    Expanded(child: _buildSearchField()),
                    if (!_isFav) ...[
                      const SizedBox(width: 8),
                      _buildFilterButton(),
                    ],
                  ],
                ),
              ),
            if (showSegments)
              Padding(
                padding: EdgeInsets.fromLTRB(24, 0, 24, showChips ? 4 : 12),
                child: _ModeSegments(
                  mode: _mode,
                  favoriteCount: _favs?.count ?? 0,
                  onChanged: _setMode,
                ),
              ),
            if (showChips) ...[
              _chipRow(_quickChips()),
              _chipRow(_categoryChips()),
            ],
            // Đệm dưới 12 hiển thị = 4 + 8 phần thừa của vùng chạm 48
            if (showChips) const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchField() {
    OutlineInputBorder border(Color c, double w) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: c, width: w),
    );
    return TextField(
      key: const Key('recipeSearchField'),
      controller: _text,
      focusNode: _focus,
      textInputAction: TextInputAction.search,
      onChanged: _onChanged,
      onSubmitted: _onSubmitted,
      onTapOutside: (_) => _focus.unfocus(),
      style: const TextStyle(fontSize: 16, color: AppColors.textPrimary),
      decoration: InputDecoration(
        hintText: _isFav ? 'Tìm trong món yêu thích' : 'Tìm tên món…',
        hintStyle: const TextStyle(color: AppColors.textMuted),
        filled: true,
        fillColor: AppColors.surfaceVariant,
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        prefixIcon: const Padding(
          padding: EdgeInsets.only(left: 14, right: 10),
          child: Icon(Icons.search, size: 20, color: AppColors.textMuted),
        ),
        prefixIconConstraints: const BoxConstraints(),
        suffixIcon: ValueListenableBuilder(
          valueListenable: _text,
          builder: (_, v, _) => v.text.isEmpty
              ? const SizedBox.shrink()
              : IconButton(
                  tooltip: 'Xóa từ khóa',
                  icon: const Icon(Icons.close, color: AppColors.textMuted),
                  onPressed: _clearQuery,
                ),
        ),
        enabledBorder: border(AppColors.outline, 1),
        focusedBorder: border(AppColors.primary, 2),
      ),
    );
  }

  Widget _buildFilterButton() {
    final badge = _c.filters.sheetBadgeCount;
    final button = Stack(
      clipBehavior: Clip.none,
      children: [
        Material(
          color: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: AppColors.outline),
          ),
          child: InkWell(
            customBorder: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            onTap: _openFilter,
            child: SizedBox(
              width: 48,
              height: 48,
              child: Center(
                child: SvgPicture.asset(
                  'assets/icons/ic_tune.svg',
                  width: 20,
                  excludeFromSemantics: true,
                ),
              ),
            ),
          ),
        ),
        if (badge > 0)
          Positioned(
            right: -6,
            top: -6,
            child: Container(
              width: 20,
              height: 20,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: AppColors.primaryDark,
                shape: BoxShape.circle,
              ),
              child: Text(
                '$badge',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.surface,
                ),
              ),
            ),
          ),
      ],
    );
    return Tooltip(message: 'Bộ lọc', child: button);
  }

  Widget _chipRow(List<Widget> chips) {
    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        itemCount: chips.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) => chips[i],
      ),
    );
  }

  List<Widget> _quickChips() {
    return [
      if (_c.hasDeclaredAllergens)
        QuickFilterChip(
          label: 'Bỏ món dị ứng',
          selected: _c.excludeAllergens,
          onTap: _c.toggleExcludeAllergens,
        )
      else
        QuickFilterChip(
          label: 'Khai báo dị ứng',
          selected: false,
          icon: Icons.add,
          onTap: () => showAllergenSheet(context),
        ),
      QuickFilterChip(
        label: 'Từ tủ lạnh',
        selected: _c.fridge,
        onTap: _c.toggleFridge,
      ),
      QuickFilterChip(
        label: '≤ 500 kcal',
        selected: _c.under500,
        onTap: _c.toggleUnder500,
      ),
      QuickFilterChip(
        label: '≤ 30 phút',
        selected: _c.under30Min,
        onTap: _c.toggleUnder30Min,
      ),
    ];
  }

  List<Widget> _categoryChips() {
    final current = _c.filters.category;
    void pick(String? c) => _c.applyFilters(_c.filters.copyWith(category: c));
    return [
      CategoryChip(
        label: 'Tất cả',
        selected: current == null,
        onTap: () => pick(null),
      ),
      for (final c in _c.categories)
        CategoryChip(
          label: categoryLabel(c),
          selected: current == c,
          onTap: () => pick(c),
        ),
    ];
  }

  Widget _buildBody() {
    final catalog = _c.catalog;
    switch (catalog.status) {
      case CatalogStatus.idle:
      case CatalogStatus.loading:
        return _buildLoading();
      case CatalogStatus.error:
        return _buildOffline();
      case CatalogStatus.ready:
        break;
    }
    final results = _c.results;
    return RefreshIndicator(
      onRefresh: _refresh,
      color: AppColors.primary,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(child: _countRow('${results.length} món')),
          if (results.isEmpty)
            SliverFillRemaining(hasScrollBody: false, child: _buildEmpty())
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 96),
              sliver: SliverList.separated(
                itemCount: results.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (_, i) => RecipeCard(
                  recipe: results[i],
                  onTap: () => _open(results[i]),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _countRow(String label) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
      child: Row(
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 14, color: AppColors.textMuted),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton.icon(
                onPressed: _openSort,
                icon: const Icon(Icons.swap_vert, size: 18),
                label: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: SortLabel(
                        _c.sort.labelVi,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.keyboard_arrow_down, size: 18),
                  ],
                ),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 32),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  // Nút cao 32 nhưng vùng chạm vẫn 48
                  tapTargetSize: MaterialTapTargetSize.padded,
                  foregroundColor: AppColors.textPrimary,
                  backgroundColor: AppColors.surface,
                  side: const BorderSide(color: AppColors.outlineStrong),
                  textStyle: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoading() {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      children: [
        _countRow('Đang tìm…'),
        for (var i = 0; i < 3; i++)
          const Padding(
            padding: EdgeInsets.fromLTRB(24, 0, 24, 12),
            child: RecipeCardSkeleton(),
          ),
      ],
    );
  }

  Widget _buildOffline() {
    return SingleChildScrollView(
      child: _EmptyState(
        icon: Icons.wifi_off,
        title: 'Không có kết nối mạng',
        message: 'Kiểm tra Wi‑Fi hoặc dữ liệu di động\nrồi thử lại.',
        action: FilledButton(
          onPressed: _c.catalog.ensureLoaded,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primaryDark,
            foregroundColor: AppColors.surface,
            minimumSize: const Size(104, 48),
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          child: const Text('Thử lại'),
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    final keepsAllergen = _c.excludeAllergens && _c.hasDeclaredAllergens;
    final f = _c.filters;
    final hasFilters = f.sheetBadgeCount > 0 || f.category != null;
    return _EmptyState(
      icon: Icons.search_off,
      title: 'Không tìm thấy món phù hợp',
      message: hasFilters
          ? 'Thử bỏ bớt bộ lọc\nhoặc đổi từ khóa.'
          : 'Thử đổi từ khóa khác.',
      // Không có bộ lọc nào để xóa thì ẩn nút
      action: !hasFilters
          ? null
          : OutlinedButton.icon(
              onPressed: _clearFilters,
              icon: const Icon(Icons.close, size: 18),
              label: const Text('Xóa bộ lọc'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 48),
                foregroundColor: AppColors.primaryDark,
                backgroundColor: AppColors.primaryContainer,
                side: const BorderSide(color: AppColors.primaryOutline),
                textStyle: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
      footnote: keepsAllergen
          ? 'Lọc dị ứng luôn được giữ để đảm bảo an toàn'
          : null,
    );
  }

  Widget _buildFavorites() {
    final favs = _favs;
    if (favs == null) return _favEmpty();
    switch (favs.status) {
      case FavoritesStatus.idle:
      case FavoritesStatus.loading:
        return _favLoading();
      case FavoritesStatus.offline:
      case FavoritesStatus.failed:
        return _favOffline();
      case FavoritesStatus.ready:
        break;
    }
    if (favs.ids.isEmpty) return _favEmpty();
    final found = _favoriteRecipes();
    if (found.isEmpty) {
      if (favs.ids.any((id) => !_resolved.containsKey(id))) {
        return _favLoading();
      }
      if (favs.ids.any((id) => _resolved[id] is LookupFailed)) {
        return _favOffline();
      }
      // Mọi món đều không còn trên Elytra
      return _favEmpty();
    }
    final hasQuery = wordsOf(_favQuery).isNotEmpty;
    final list = hasQuery
        ? [
            for (final r in found)
              if (matchTitle(r.title, _favQuery) != null) r,
          ]
        : found;
    return RefreshIndicator(
      onRefresh: _refreshFavorites,
      color: AppColors.primary,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
              child: Text(
                '${list.length} món · mới thích gần đây ở trên',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                ),
              ),
            ),
          ),
          if (list.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: _EmptyState(
                icon: Icons.search_off,
                title: 'Không tìm thấy món phù hợp',
                message: 'Thử đổi từ khóa khác.',
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 120),
              sliver: SliverList.separated(
                itemCount: list.length,
                separatorBuilder: (_, _) => const SizedBox(height: 16),
                itemBuilder: (_, i) => RecipeCard(
                  key: ValueKey(list[i].id),
                  recipe: list[i],
                  onTap: () => _open(list[i]),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _favLoading() {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
      children: [
        for (var i = 0; i < 3; i++)
          const Padding(
            padding: EdgeInsets.only(bottom: 16),
            child: RecipeCardSkeleton(),
          ),
      ],
    );
  }

  Widget _favEmpty() {
    return _FavoriteMessage(
      icon: Icons.favorite_border,
      iconColor: AppColors.favorite,
      iconBackground: AppColors.favoriteContainer,
      title: 'Chưa có món yêu thích',
      message: 'Chạm ♡ trên món bạn thích để lưu lại và xem nhanh ở đây.',
      action: 'Khám phá món ăn',
      onAction: () => _setMode(RecipeListMode.all),
    );
  }

  Widget _favOffline() {
    return _FavoriteMessage(
      icon: Icons.wifi_off,
      iconColor: AppColors.textMuted,
      iconBackground: AppColors.surfaceVariant,
      title: 'Không có kết nối mạng',
      message:
          'Kiểm tra kết nối rồi thử lại. Món yêu thích sẽ hiện khi có mạng.',
      action: 'Thử lại',
      onAction: _retryFavorites,
    );
  }

  Widget _buildSuggestions() {
    final recent = _c.recentSearches;
    final popular = _c.popular;
    const heading = TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w600,
      color: AppColors.textPrimary,
    );
    return Material(
      color: AppColors.surface,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(0, 16, 0, 24),
        children: [
          if (recent.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 12, 0),
              child: Row(
                children: [
                  const Expanded(child: Text('Tìm gần đây', style: heading)),
                  TextButton(
                    onPressed: _c.clearRecents,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.primaryDark,
                    ),
                    child: const Text('Xóa tất cả'),
                  ),
                ],
              ),
            ),
            for (final q in recent)
              ListTile(
                contentPadding: const EdgeInsets.only(left: 24, right: 12),
                leading: const Icon(Icons.history, color: AppColors.textSubtle),
                title: Text(
                  q,
                  style: const TextStyle(color: AppColors.textPrimary),
                ),
                trailing: IconButton(
                  tooltip: 'Xóa khỏi tìm gần đây',
                  icon: const Icon(Icons.close, color: AppColors.textSubtle),
                  onPressed: () => _c.removeRecent(q),
                ),
                onTap: () => _useRecent(q),
              ),
            const SizedBox(height: 16),
          ],
          if (popular.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text('Món phổ biến', style: heading),
            ),
            for (final r in popular)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 4,
                ),
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox.square(
                    dimension: 48,
                    child: RecipeImage(url: r.imageUrl, iconSize: 20),
                  ),
                ),
                title: Text(
                  displayTitle(r.title),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.textPrimary),
                ),
                subtitle: Text(
                  '${_kcal.format(r.kcal)} kcal · ${categoryLabel(r.category)}'
                  ' · ${formatDuration(r.totalMinutes)}',
                  style: const TextStyle(color: AppColors.textMuted),
                ),
                onTap: () => _open(r),
              ),
          ],
        ],
      ),
    );
  }
}

/// Khối giữa màn: icon tròn, tiêu đề, lời nhắn, nút hành động
class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.message,
    this.action,
    this.footnote,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;
  final String? footnote;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 48, 24, 96),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.surface,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.outline),
              ),
              child: Icon(icon, size: 30, color: AppColors.textSubtle),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 15, color: AppColors.textMuted),
            ),
            if (action != null) ...[const SizedBox(height: 20), action!],
            if (footnote != null) ...[
              const SizedBox(height: 16),
              Text(
                footnote!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Segmented "Tất cả | Cộng đồng | Yêu thích (n)": cao 50, mỗi đoạn 40, vùng chạm cả 1/3 hàng.
class _ModeSegments extends StatelessWidget {
  const _ModeSegments({
    required this.mode,
    required this.favoriteCount,
    required this.onChanged,
  });

  final RecipeListMode mode;
  final int favoriteCount;
  final ValueChanged<RecipeListMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final fav = mode == RecipeListMode.favorites;
    final community = mode == RecipeListMode.community;
    return Container(
      height: 50,
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.outline),
      ),
      child: Row(
        children: [
          Expanded(
            child: _Segment(
              label: 'Tất cả',
              selected: mode == RecipeListMode.all,
              selectedColor: AppColors.surface,
              padding: const EdgeInsets.fromLTRB(4, 4, 2, 4),
              onTap: () => onChanged(RecipeListMode.all),
            ),
          ),
          Expanded(
            child: _Segment(
              label: 'Cộng đồng',
              selected: community,
              selectedColor: AppColors.primaryContainer,
              // 3 đoạn: icon chỉ hiện ở đoạn đang chọn cho vừa bề ngang (cong-dong-01)
              icon: community ? Icons.people : null,
              iconColor: AppColors.primaryDark,
              padding: const EdgeInsets.fromLTRB(2, 4, 2, 4),
              onTap: () => onChanged(RecipeListMode.community),
            ),
          ),
          Expanded(
            child: _Segment(
              label: 'Yêu thích ($favoriteCount)',
              selected: fav,
              selectedColor: AppColors.favoriteContainer,
              icon: fav ? Icons.favorite : null,
              iconColor: AppColors.favorite,
              padding: const EdgeInsets.fromLTRB(2, 4, 4, 4),
              onTap: () => onChanged(RecipeListMode.favorites),
            ),
          ),
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.selected,
    required this.selectedColor,
    required this.padding,
    required this.onTap,
    this.icon,
    this.iconColor,
  });

  final String label;
  final bool selected;
  final Color selectedColor;
  final EdgeInsets padding;
  final VoidCallback onTap;
  final IconData? icon;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: padding,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? selectedColor : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
            ),
            // Màn hẹp (360) không vừa "icon + Cộng đồng" thì thu nhỏ nhẹ cả đoạn
            // thay vì cắt chữ thành "Cộng đ…"
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 16, color: iconColor),
                    const SizedBox(width: 4),
                  ],
                  Text(
                    label,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      color: selected
                          ? AppColors.textPrimary
                          : AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Khung trắng trong danh sách Yêu thích (fav-02 trống, fav-04 mất mạng).
class _FavoriteMessage extends StatelessWidget {
  const _FavoriteMessage({
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
    required this.title,
    required this.message,
    required this.action,
    required this.onAction,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBackground;
  final String title;
  final String message;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 120),
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.outline),
        ),
        child: Column(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: iconBackground,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 30, color: iconColor),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: AppColors.textMuted),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: onAction,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primaryDark,
                  foregroundColor: AppColors.surface,
                  minimumSize: const Size(0, 52),
                  shape: const StadiumBorder(),
                  textStyle: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                child: Text(action),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
