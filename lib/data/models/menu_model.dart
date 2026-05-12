import 'package:cloud_firestore/cloud_firestore.dart';

enum MealSlot { lunch, dinner }

extension MealSlotExtension on MealSlot {
  String get value => this == MealSlot.lunch ? 'lunch' : 'dinner';
  static MealSlot fromString(String s) =>
      s == 'lunch' ? MealSlot.lunch : MealSlot.dinner;
}

class MenuItemModel {
  final String id;
  final String date; // yyyy-MM-dd
  final MealSlot slot; // lunch or dinner
  final String itemName; // e.g. Chicken Qorma + Roti
  final double price; // e.g. 150.0
  final DateTime? createdAt;

  const MenuItemModel({
    required this.id,
    required this.date,
    required this.slot,
    required this.itemName,
    required this.price,
    this.createdAt,
  });

  factory MenuItemModel.fromMap(Map<String, dynamic> map, String id) {
    return MenuItemModel(
      id: id,
      date: map['date'] ?? '',
      slot: MealSlotExtension.fromString(map['slot'] ?? 'lunch'),
      itemName: map['itemName'] ?? '',
      price: (map['price'] as num?)?.toDouble() ?? 0.0,
      createdAt: (map['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'date': date,
      'slot': slot.value,
      'itemName': itemName,
      'price': price,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }
}
