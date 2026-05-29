import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/date_utils.dart';
import '../../../data/models/menu_model.dart';
import '../../../providers/menu_provider.dart';

class MenuManagementScreen extends ConsumerStatefulWidget {
  const MenuManagementScreen({super.key});

  @override
  ConsumerState<MenuManagementScreen> createState() =>
      _MenuManagementScreenState();
}

class _MenuManagementScreenState extends ConsumerState<MenuManagementScreen> {
  DateTime _selectedDate = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final weekDays = MessDateUtils.currentWeekDays(DateTime.now());
    final weekMenu = ref.watch(weekMenuStreamProvider);

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.darkBackground
          : AppColors.lightBackground,
      appBar: AppBar(
        title: const Text(
          'Menu Management',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: isDark
            ? AppColors.darkSurface
            : AppColors.lightSurface,
        foregroundColor: isDark
            ? AppColors.darkTextPrimary
            : AppColors.lightTextPrimary,
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline_rounded),
            onPressed: () => _showAddMenuDialog(context, _selectedDate),
            tooltip: 'Add menu item',
          ),
        ],
      ),
      body: Column(
        children: [
          // Day selector
          Container(
            height: 72,
            color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              itemCount: weekDays.length,
              itemBuilder: (context, index) {
                final date = weekDays[index];
                final isSelected = MessDateUtils.isSameDay(date, _selectedDate);
                const dayNames = [
                  'Mon',
                  'Tue',
                  'Wed',
                  'Thu',
                  'Fri',
                  'Sat',
                  'Sun',
                ];

                return GestureDetector(
                  onTap: () => setState(() => _selectedDate = date),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.primary
                          : isDark
                          ? AppColors.darkCard
                          : AppColors.lightBackground,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected
                            ? AppColors.primary
                            : isDark
                            ? AppColors.darkBorder
                            : AppColors.lightBorder,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          dayNames[date.weekday - 1],
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: isSelected
                                ? Colors.white
                                : isDark
                                ? AppColors.darkTextSecondary
                                : AppColors.lightTextSecondary,
                          ),
                        ),
                        Text(
                          '${date.day}',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: isSelected
                                ? Colors.white
                                : isDark
                                ? AppColors.darkTextPrimary
                                : AppColors.lightTextPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // Menu items for selected date
          Expanded(
            child: weekMenu.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => const Center(child: Text('Failed to load menu')),
              data: (menuMap) {
                final dateKey = MessDateUtils.toDateKey(_selectedDate);
                final items = menuMap[dateKey] ?? [];

                if (items.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.no_meals_rounded,
                          size: 48,
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.lightTextSecondary,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'No menu items for this day',
                          style: TextStyle(
                            color: isDark
                                ? AppColors.darkTextSecondary
                                : AppColors.lightTextSecondary,
                          ),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: () =>
                              _showAddMenuDialog(context, _selectedDate),
                          icon: const Icon(Icons.add),
                          label: const Text('Add Menu Item'),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(20),
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final item = items[index];
                    final color = item.slot == MealSlot.lunch
                        ? AppColors.lunchColor
                        : AppColors.dinnerColor;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.darkCard
                            : AppColors.lightSurface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isDark
                              ? AppColors.darkBorder
                              : AppColors.lightBorder,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              item.slot == MealSlot.lunch ? 'LUNCH' : 'DINNER',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: color,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.itemName,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: isDark
                                        ? AppColors.darkTextPrimary
                                        : AppColors.lightTextPrimary,
                                  ),
                                ),
                                Text(
                                  'Rs. ${item.price.toStringAsFixed(0)}',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: isDark
                                        ? AppColors.darkTextSecondary
                                        : AppColors.lightTextSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // Edit and delete
                          IconButton(
                            icon: const Icon(Icons.edit_outlined, size: 18),
                            color: isDark
                                ? AppColors.darkTextSecondary
                                : AppColors.lightTextSecondary,
                            onPressed: () => _showEditMenuDialog(context, item),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, size: 18),
                            color: AppColors.error,
                            onPressed: () => _confirmDelete(context, item.id),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddMenuDialog(context, _selectedDate),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add Item'),
      ),
    );
  }

  void _showAddMenuDialog(BuildContext context, DateTime date) {
    _showMenuDialog(context, date: date);
  }

  void _showEditMenuDialog(BuildContext context, MenuItemModel item) {
    _showMenuDialog(
      context,
      date: DateTime.parse(item.date),
      existingItem: item,
    );
  }

  void _showMenuDialog(
    BuildContext context, {
    required DateTime date,
    MenuItemModel? existingItem,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? AppColors.darkCard : AppColors.lightSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      // Use a StatefulWidget so controllers are properly disposed on close
      builder: (context) => _MenuDialogContent(
        date: date,
        existingItem: existingItem,
        onSave: (item) async {
          if (existingItem == null) {
            await ref.read(menuNotifierProvider.notifier).addItem(item);
          } else {
            await ref.read(menuNotifierProvider.notifier).updateItem(item);
          }
          if (context.mounted) Navigator.pop(context);
        },
      ),
    );
  }

  void _confirmDelete(BuildContext context, String id) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Menu Item'),
        content: const Text('Are you sure you want to delete this menu item?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              await ref.read(menuNotifierProvider.notifier).deleteItem(id);
              
              if (context.mounted) Navigator.pop(context);
            },
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────
// MENU DIALOG CONTENT
// StatefulWidget so TextEditingControllers are properly disposed
// ─────────────────────────────────────
class _MenuDialogContent extends StatefulWidget {
  final DateTime date;
  final MenuItemModel? existingItem;
  final Future<void> Function(MenuItemModel item) onSave;

  const _MenuDialogContent({
    required this.date,
    required this.existingItem,
    required this.onSave,
  });

  @override
  State<_MenuDialogContent> createState() => _MenuDialogContentState();
}

class _MenuDialogContentState extends State<_MenuDialogContent> {
  late final TextEditingController _nameController;
  late final TextEditingController _priceController;
  late MealSlot _selectedSlot;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.existingItem?.itemName ?? '',
    );
    _priceController = TextEditingController(
      text: widget.existingItem?.price.toStringAsFixed(0) ?? '',
    );
    _selectedSlot = widget.existingItem?.slot ?? MealSlot.lunch;
  }

  @override
  void dispose() {
    // Properly dispose controllers — this was the memory leak (BUG-07)
    _nameController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.existingItem == null ? 'Add Menu Item' : 'Edit Menu Item',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: isDark
                  ? AppColors.darkTextPrimary
                  : AppColors.lightTextPrimary,
            ),
          ),
          const SizedBox(height: 20),

          // Meal slot selector
          Row(
            children: [
              _SlotChip(
                label: 'Lunch',
                color: AppColors.lunchColor,
                isSelected: _selectedSlot == MealSlot.lunch,
                onTap: () => setState(() => _selectedSlot = MealSlot.lunch),
              ),
              const SizedBox(width: 10),
              _SlotChip(
                label: 'Dinner',
                color: AppColors.dinnerColor,
                isSelected: _selectedSlot == MealSlot.dinner,
                onTap: () => setState(() => _selectedSlot = MealSlot.dinner),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Item name
          TextField(
            controller: _nameController,
            style: TextStyle(
              color: isDark
                  ? AppColors.darkTextPrimary
                  : AppColors.lightTextPrimary,
            ),
            decoration: InputDecoration(
              labelText: 'Menu Item',
              hintText: 'e.g. Chicken Qorma + Roti',
              filled: true,
              fillColor: isDark
                  ? AppColors.darkSurface
                  : AppColors.lightBackground,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                ),
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Price
          TextField(
            controller: _priceController,
            keyboardType: TextInputType.number,
            style: TextStyle(
              color: isDark
                  ? AppColors.darkTextPrimary
                  : AppColors.lightTextPrimary,
            ),
            decoration: InputDecoration(
              labelText: 'Price (Rs.)',
              hintText: 'e.g. 150',
              filled: true,
              fillColor: isDark
                  ? AppColors.darkSurface
                  : AppColors.lightBackground,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                ),
              ),
            ),
          ),

          const SizedBox(height: 20),

          // Save button
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: () async {
                final name = _nameController.text.trim();
                final priceText = _priceController.text.trim();
                final price = double.tryParse(priceText) ?? 0;

                if (name.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Please enter a menu item name.'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                  return;
                }
                if (price <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Please enter a valid price greater than 0.'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                  return;
                }

                final item = widget.existingItem != null
                    ? widget.existingItem!.copyWith(
                        itemName: name,
                        price: price,
                        slot: _selectedSlot,
                      )
                    : MenuItemModel.create(
                        date: widget.date,
                        slot: _selectedSlot,
                        itemName: name,
                        price: price,
                      );

                await widget.onSave(item);
              },
              child: Text(
                widget.existingItem == null ? 'Add Item' : 'Save Changes',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SlotChip extends StatelessWidget {
  final String label;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  const _SlotChip({
    required this.label,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? color : Colors.grey.shade400,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: isSelected ? color : Colors.grey,
          ),
        ),
      ),
    );
  }
}
