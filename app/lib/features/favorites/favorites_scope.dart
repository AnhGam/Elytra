import 'package:flutter/widgets.dart';

import 'favorites_store.dart';

/// Chia sẻ [FavoritesStore] cho cây widget bên dưới.
class FavoritesScope extends InheritedNotifier<FavoritesStore> {
  const FavoritesScope({super.key, required FavoritesStore store, required super.child})
      : super(notifier: store);

  /// Như [of] nhưng trả null khi không có FavoritesScope phía trên.
  static FavoritesStore? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<FavoritesScope>()?.notifier;

  static FavoritesStore of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<FavoritesScope>();
    if (scope == null) {
      throw FlutterError('FavoritesScope.of() được gọi khi không có FavoritesScope phía trên.');
    }
    return scope.notifier!;
  }
}
