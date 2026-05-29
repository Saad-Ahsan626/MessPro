import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/menu_model.dart';
import '../data/repositories/menu_repository.dart';
import 'attendance_provider.dart'; // for serverTimeProvider

final menuRepositoryProvider = Provider<MenuRepository>(
  (ref) => MenuRepository(),
);

// Stream week menu — real-time, auto-updates.
// Watches serverTimeProvider so this stream is recreated whenever
// serverTimeProvider is invalidated (e.g. app resume, manual refresh).
// This prevents showing a stale week's menu when the app is kept open
// past midnight into a new ISO week.
final weekMenuStreamProvider = StreamProvider<Map<String, List<MenuItemModel>>>(
  (ref) {
    // Fall back to device time while the server time future is still loading.
    final serverTime = ref.watch(serverTimeProvider);
    final now = serverTime.asData?.value ?? DateTime.now();
    final repo = ref.watch(menuRepositoryProvider);
    return repo.weekMenuStream(now);
  },
);

// Menu management notifier
class MenuNotifier extends StateNotifier<AsyncValue<void>> {
  final MenuRepository _repo;

  MenuNotifier(this._repo) : super(const AsyncValue.data(null));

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
      return MenuNotifier(ref.watch(menuRepositoryProvider));
    });
