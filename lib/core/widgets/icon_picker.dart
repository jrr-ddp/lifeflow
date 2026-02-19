import 'package:flutter/material.dart';

class IconPicker extends StatelessWidget {
  final String? selectedIcon;
  final Function(String) onIconSelected;

  const IconPicker({
    super.key,
    this.selectedIcon,
    required this.onIconSelected,
  });

  // Popular Material Icons for categories
  static const Map<String, IconData> availableIcons = {
    'restaurant': Icons.restaurant,
    'fastfood': Icons.fastfood,
    'local_cafe': Icons.local_cafe,
    'directions_car': Icons.directions_car,
    'local_gas_station': Icons.local_gas_station,
    'local_taxi': Icons.local_taxi,
    'shopping_bag': Icons.shopping_bag,
    'shopping_cart': Icons.shopping_cart,
    'card_giftcard': Icons.card_giftcard,
    'movie': Icons.movie,
    'sports_esports': Icons.sports_esports,
    'music_note': Icons.music_note,
    'receipt': Icons.receipt,
    'lightbulb': Icons.lightbulb,
    'water_drop': Icons.water_drop,
    'local_hospital': Icons.local_hospital,
    'medication': Icons.medication,
    'fitness_center': Icons.fitness_center,
    'school': Icons.school,
    'book': Icons.book,
    'laptop': Icons.laptop,
    'spa': Icons.spa,
    'brush': Icons.brush,
    'checkroom': Icons.checkroom,
    'work': Icons.work,
    'savings': Icons.savings,
    'account_balance': Icons.account_balance,
    'home': Icons.home,
    'apartment': Icons.apartment,
    'bed': Icons.bed,
    'phone': Icons.phone,
    'wifi': Icons.wifi,
    'pets': Icons.pets,
    'child_care': Icons.child_care,
    'flight': Icons.flight,
    'hotel': Icons.hotel,
    'beach_access': Icons.beach_access,
    'sports_soccer': Icons.sports_soccer,
    'videogame_asset': Icons.videogame_asset,
    'camera': Icons.camera,
    'headphones': Icons.headphones,
    'star': Icons.star,
    'favorite': Icons.favorite,
    'attach_money': Icons.attach_money,
    'credit_card': Icons.credit_card,
    'more_horiz': Icons.more_horiz,
  };

  static IconData getIcon(String iconKey) {
    return availableIcons[iconKey] ?? Icons.category;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Choose Icon'),
      content: SizedBox(
        width: double.maxFinite,
        height: 400,
        child: GridView.builder(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
          ),
          itemCount: availableIcons.length,
          itemBuilder: (context, index) {
            final entry = availableIcons.entries.elementAt(index);
            final iconKey = entry.key;
            final iconData = entry.value;
            final isSelected = selectedIcon == iconKey;

            return InkWell(
              onTap: () {
                onIconSelected(iconKey);
                Navigator.pop(context);
              },
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(
                    color: isSelected
                        ? Theme.of(context).colorScheme.primary
                        : Colors.grey.shade300,
                    width: isSelected ? 3 : 1,
                  ),
                  borderRadius: BorderRadius.circular(8),
                  color: isSelected
                      ? Theme.of(context).colorScheme.primaryContainer
                      : null,
                ),
                child: Icon(
                  iconData,
                  size: 32,
                  color: isSelected
                      ? Theme.of(context).colorScheme.primary
                      : null,
                ),
              ),
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ],
    );
  }
}
