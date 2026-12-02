import 'package:elytra/features/recipes/recipe_catalog.dart';
import 'package:elytra/features/recipes/recipe_lookup.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_recipe_repository.dart';
import '../helpers/recipe_fixtures.dart';

void main() {
  late FakeRecipeRepository repo;
  late RecipeCatalog catalog;
  setUp(() {
    repo = FakeRecipeRepository();
    catalog = RecipeCatalog(repo: repo);
  });

  test('id có trong catalog thì không gọi fetchDetail; id trùng tra 1 lần', () async {
    repo.recipes = [recipe(id: 'a')];
    repo.details['b'] = detail(id: 'b');
    final r = await RecipeLookup(catalog: catalog, repo: repo).resolve(['a', 'b', 'b', 'a']);
    expect(r['a'], isA<LookupFound>());
    expect(r['b'], isA<LookupFound>());
    expect(repo.detailCalls, ['b']);
  });

  test('H10 catalog lỗi: mọi id qua fetchDetail, mỗi id 1 lần', () async {
    repo.failCatalogWith = Exception('offline');
    repo.details['a'] = detail(id: 'a');
    final r = await RecipeLookup(catalog: catalog, repo: repo).resolve(['a', 'c', 'a']);
    expect(repo.detailCalls..sort(), ['a', 'c']);
    expect(r['c'], isA<LookupGone>());
  });

  test('fetchDetail ném lỗi → LookupFailed, không ảnh hưởng id khác', () async {
    repo.failDetail = {'x'};
    repo.details['y'] = detail(id: 'y');
    final r = await RecipeLookup(catalog: catalog, repo: repo).resolve(['x', 'y']);
    expect(r['x'], isA<LookupFailed>());
    expect(r['y'], isA<LookupFound>());
  });
}
