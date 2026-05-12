import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/menu_model.dart';
import '../../core/utils/date_utils.dart';

class MenuRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String _collection = 'menu';

  // Stream menu for a specific date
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

  // Get menu for entire week
  Future<Map<String, List<MenuItemModel>>> getWeekMenu(
    List<DateTime> weekDays,
  ) async {
    final Map<String, List<MenuItemModel>> result = {};
    final dateKeys = weekDays.map(MessDateUtils.toDateKey).toList();

    // Query all menu items for the week in one call
    final snap = await _firestore
        .collection(_collection)
        .where('date', whereIn: dateKeys)
        .get();

    // Initialize empty lists
    for (final key in dateKeys) {
      result[key] = [];
    }

    for (final doc in snap.docs) {
      final item = MenuItemModel.fromMap(doc.data(), doc.id);
      result[item.date]?.add(item);
    }

    return result;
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
