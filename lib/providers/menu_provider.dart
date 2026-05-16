import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/menu_model.dart';
import '../data/repositories/menu_repository.dart';

final menuRepositoryProvider = Provider<MenuRepository>(
  (ref) => MenuRepository(),
);

// Stream week menu — real-time, auto-updates
// Single query by weekNumber (not 7 date strings)
final weekMenuStreamProvider = StreamProvider<Map<String, List<MenuItemModel>>>(
  (ref) {
    final repo = ref.watch(menuRepositoryProvider);
    return repo.weekMenuStream(DateTime.now());
  },
);

// Menu management notifier
class MenuNotifier extends StateNotifier<AsyncValue<void>> {
  final MenuRepository _repo;
  final Ref _ref;

  MenuNotifier(this._repo, this._ref) : super(const AsyncValue.data(null));

  Future<void> addItem(MenuItemModel item) async {
    state = const AsyncValue.loading();
    try {
      await _repo.addMenuItem(item);
      // Stream auto-updates — no manual invalidation needed
      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> updateItem(MenuItemModel item) async {
    state = const AsyncValue.loading();
    try {
      await _repo.updateMenuItem(item);
      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> deleteItem(String id) async {
    state = const AsyncValue.loading();
    try {
      await _repo.deleteMenuItem(id);
      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}

final menuNotifierProvider =
    StateNotifierProvider<MenuNotifier, AsyncValue<void>>((ref) {
      return MenuNotifier(ref.watch(menuRepositoryProvider), ref);
    });
