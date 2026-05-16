import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/menu_model.dart';
import '../../core/utils/date_utils.dart';

class MenuRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String _collection = 'menu';

  // ─────────────────────────────────────
  // Stream menu for today
  // ─────────────────────────────────────
  Stream<List<MenuItemModel>> menuStream(DateTime date) {
    final dateKey = MessDateUtils.toDateKey(date);
    return _firestore
        .collection(_collection)
        .where('date', isEqualTo: dateKey)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => MenuItemModel.fromMap(d.data(), d.id))
              .toList(),
        );
  }

  // ─────────────────────────────────────
  // Get week menu by week number
  // Single query instead of whereIn 7 dates
  // ─────────────────────────────────────
  Future<Map<String, List<MenuItemModel>>> getWeekMenu(
    DateTime anyDayInWeek,
  ) async {
    final week = MessDateUtils.weekNumber(anyDayInWeek);
    final year = anyDayInWeek.year;

    final snap = await _firestore
        .collection(_collection)
        .where('weekNumber', isEqualTo: week)
        .where('year', isEqualTo: year)
        .get();

    final Map<String, List<MenuItemModel>> result = {};

    for (final doc in snap.docs) {
      final item = MenuItemModel.fromMap(doc.data(), doc.id);
      result.putIfAbsent(item.date, () => []);
      result[item.date]!.add(item);
    }

    return result;
  }

  // Stream week menu — real-time updates
  Stream<Map<String, List<MenuItemModel>>> weekMenuStream(
    DateTime anyDayInWeek,
  ) {
    final week = MessDateUtils.weekNumber(anyDayInWeek);
    final year = anyDayInWeek.year;

    return _firestore
        .collection(_collection)
        .where('weekNumber', isEqualTo: week)
        .where('year', isEqualTo: year)
        .snapshots()
        .map((snap) {
          final Map<String, List<MenuItemModel>> result = {};
          for (final doc in snap.docs) {
            final item = MenuItemModel.fromMap(doc.data(), doc.id);
            result.putIfAbsent(item.date, () => []);
            result[item.date]!.add(item);
          }
          return result;
        });
  }

  // Manager — add menu item
  Future<void> addMenuItem(MenuItemModel item) async {
    await _firestore.collection(_collection).add(item.toMap());
  }

  // Manager — update menu item
  Future<void> updateMenuItem(MenuItemModel item) async {
    await _firestore.collection(_collection).doc(item.id).update(item.toMap());
  }

  // Manager — delete menu item
  Future<void> deleteMenuItem(String id) async {
    await _firestore.collection(_collection).doc(id).delete();
  }
}
