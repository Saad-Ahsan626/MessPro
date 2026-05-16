import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/utils/date_utils.dart';

enum MealSlot { lunch, dinner }

extension MealSlotExtension on MealSlot {
  String get value => this == MealSlot.lunch ? 'lunch' : 'dinner';

  static MealSlot fromString(String s) =>
      s == 'lunch' ? MealSlot.lunch : MealSlot.dinner;
}

class MenuItemModel {
  final String id;
  final String date; // yyyy-MM-dd
  final int weekNumber; // ISO week number — for faster queries
  final int year;
  final MealSlot slot;
  final String itemName;
  final double price;
  final DateTime? createdAt;

  const MenuItemModel({
    required this.id,
    required this.date,
    required this.weekNumber,
    required this.year,
    required this.slot,
    required this.itemName,
    required this.price,
    this.createdAt,
  });

  factory MenuItemModel.create({
    required DateTime date,
    required MealSlot slot,
    required String itemName,
    required double price,
  }) {
    return MenuItemModel(
      id: '',
      date: MessDateUtils.toDateKey(date),
      weekNumber: MessDateUtils.weekNumber(date),
      year: date.year,
      slot: slot,
      itemName: itemName,
      price: price,
    );
  }

  factory MenuItemModel.fromMap(Map<String, dynamic> map, String id) {
    return MenuItemModel(
      id: id,
      date: map['date'] ?? '',
      weekNumber: map['weekNumber'] ?? 0,
      year: map['year'] ?? 0,
      slot: MealSlotExtension.fromString(map['slot'] ?? 'lunch'),
      itemName: map['itemName'] ?? '',
      price: (map['price'] as num?)?.toDouble() ?? 0.0,
      createdAt: (map['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'date': date,
      'weekNumber': weekNumber,
      'year': year,
      'slot': slot.value,
      'itemName': itemName,
      'price': price,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }

  MenuItemModel copyWith({String? itemName, double? price, MealSlot? slot}) {
    return MenuItemModel(
      id: id,
      date: date,
      weekNumber: weekNumber,
      year: year,
      slot: slot ?? this.slot,
      itemName: itemName ?? this.itemName,
      price: price ?? this.price,
      createdAt: createdAt,
    );
  }
}
