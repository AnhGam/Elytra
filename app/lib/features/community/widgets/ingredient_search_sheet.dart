import 'dart:async';

import 'package:flutter/material.dart';

import 'package:elytra/core/theme.dart';
import 'package:elytra/features/meal_logs/budget_view.dart';
import 'package:elytra/features/meal_logs/food_search_repository.dart';
import 'package:elytra/features/meal_logs/meal_log_models.dart';
import 'package:elytra/features/meal_logs/widgets/food_row.dart';
import 'package:elytra/features/recipes/widgets/sheet_frame.dart';

/// Sheet "Thêm nguyên liệu" (form-05). [added]: id → "150 g" của nguyên liệu đã
/// có trong nháp (được đánh dấu "Đã thêm"). Trả nguyên liệu đã chọn, huỷ thì null.
Future<FoodHit?> showIngredientSearchSheet(
  BuildContext context, {
  required FoodSearchRepository search,
  Map<String, String> added = const {},
  String title = 'Thêm nguyên liệu',
}) {
  return showAppSheet<FoodHit>(
    context,
    (_) => IngredientSearchSheet(search: search, added: added, title: title),
  );
}

class IngredientSearchSheet extends StatefulWidget {
  const IngredientSearchSheet({
    super.key,
    required this.search,
    this.added = const {},
    this.title = 'Thêm nguyên liệu',
  });

  final FoodSearchRepository search;
  final Map<String, String> added;
  final String title;

  @override
  State<IngredientSearchSheet> createState() => _IngredientSearchSheetState();
}

enum _Status { loading, ready, error }

class _IngredientSearchSheetState extends State<IngredientSearchSheet> {
  final _query = TextEditingController();
  Timer? _debounce;
  int _seq = 0;
  _Status _status = _Status.loading;
  List<FoodHit> _hits = const [];
  bool _offline = false;

  @override
  void initState() {
    super.initState();
    unawaited(_run());
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _query.dispose();
    super.dispose();
  }

  void _onChanged(String _) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () => unawaited(_run()));
  }

  Future<void> _run() async {
    final seq = ++_seq;
    final q = _query.text;
    setState(() => _status = _Status.loading);
    try {
      var hits = <FoodHit>[];
      if (normalizeFoodQuery(q) == null) {
        hits = await widget.search.searchIngredients(q, featured: true);
        if (hits.isEmpty && seq == _seq) hits = await widget.search.searchIngredients(q);
      } else {
        hits = await widget.search.searchIngredients(q);
      }
      if (!mounted || seq != _seq) return;
      setState(() {
        _hits = hits;
        _status = _Status.ready;
      });
    } catch (e) {
      if (!mounted || seq != _seq) return;
      setState(() {
        _offline = e is FoodSearchOffline;
        _status = _Status.error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height * 0.85;
    return SizedBox(
      height: height,
      child: SheetFrame(
        title: widget.title,
        scrollBody: false,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 4, 24, 0),
              child: TextField(
                key: const Key('ingredient-search'),
                controller: _query,
                autofocus: true,
                textInputAction: TextInputAction.search,
                onChanged: _onChanged,
                style: const TextStyle(fontSize: 16, color: AppColors.textPrimary),
                decoration: InputDecoration(
                  hintText: 'Tìm nguyên liệu',
                  hintStyle: const TextStyle(color: AppColors.textMuted),
                  prefixIcon: const Icon(Icons.search, color: AppColors.textMuted),
                  suffixIcon: _query.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Xoá từ khoá',
                          onPressed: () {
                            _query.clear();
                            _onChanged('');
                          },
                          icon: const Icon(Icons.close, color: AppColors.textMuted),
                        ),
                  filled: true,
                  fillColor: AppColors.surface,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.outlineStrong),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.primary, width: 2),
                  ),
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 16, 24, 8),
              child: Text('Số liệu cho 100 g phần ăn được',
                  style: TextStyle(fontSize: 13, color: AppColors.textMuted)),
            ),
            Expanded(child: _results()),
          ],
        ),
      ),
    );
  }

  Widget _results() {
    switch (_status) {
      case _Status.loading:
        return ListView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          children: const [
            FoodTileSkeleton(),
            SizedBox(height: 8),
            FoodTileSkeleton(),
            SizedBox(height: 8),
            FoodTileSkeleton(),
          ],
        );
      case _Status.error:
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Text(
                _offline
                    ? 'Không có kết nối mạng. Kiểm tra rồi thử lại.'
                    : 'Không tìm được nguyên liệu, thử lại sau.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14, color: AppColors.textMuted),
              ),
              TextButton(
                onPressed: () => unawaited(_run()),
                style: TextButton.styleFrom(
                    foregroundColor: AppColors.primaryDark, minimumSize: const Size(0, 48)),
                child: const Text('Thử lại'),
              ),
            ],
          ),
        );
      case _Status.ready:
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
          itemCount: _hits.length + 1,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (_, i) {
            if (i == _hits.length) {
              return Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  _hits.isEmpty
                      ? 'Không tìm thấy nguyên liệu phù hợp. Nguyên liệu đã tắt không hiện ở đây.'
                      : 'Nguyên liệu đã tắt không hiện ở đây.',
                  style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
                ),
              );
            }
            final h = _hits[i];
            final p = h.per100;
            final macro =
                'P ${formatGram(p.proteinG)} · C ${formatGram(p.carbsG)} · F ${formatGram(p.fatG)} g';
            final added = widget.added[h.id];
            return FoodResultTile(
              key: Key('hit-${h.id}'),
              name: h.name,
              macroLine: added == null ? macro : 'Đã thêm $added · $macro',
              kcalValue: formatKcal(p.kcal),
              kcalUnit: 'kcal',
              onTap: () => Navigator.of(context).pop(h),
            );
          },
        );
    }
  }
}
