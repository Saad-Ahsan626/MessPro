import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/menu_model.dart';
import '../data/repositories/menu_repository.dart';
import '../core/utils/date_utils.dart';

final menuRepositoryProvider = Provider<MenuRepository>((ref) {
  return MenuRepository();
});

// Today's menu stream
final todayMenuProvider = StreamProvider<List<MenuItemModel>>((ref) {
  final repo = ref.watch(menuRepositoryProvider);
  return repo.menuStream(DateTime.now());
});

// Week menu provider
final weekMenuProvider = FutureProvider<Map<String, List<MenuItemModel>>>((
  ref,
) async {
  final repo = ref.watch(menuRepositoryProvider);
  final weekDays = MessDateUtils.currentWeekDays(DateTime.now());
  return repo.getWeekMenu(weekDays);
});

// Menu management notifier (for manager)
class MenuNotifier extends StateNotifier<AsyncValue<void>> {
  final MenuRepository _repo;

  MenuNotifier(this._repo) : super(const AsyncValue.data(null));

  Future<void> addItem(MenuItemModel item) async {
    state = const AsyncValue.loading();
    try {
      await _repo.addMenuItem(item);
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
      return MenuNotifier(ref.watch(menuRepositoryProvider));
    });
