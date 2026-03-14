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
    // Food & Dining
    'restaurant': Icons.restaurant,
    'fastfood': Icons.fastfood,
    'local_cafe': Icons.local_cafe,
    'local_pizza': Icons.local_pizza,
    'lunch_dining': Icons.lunch_dining,
    'dinner_dining': Icons.dinner_dining,
    'breakfast_dining': Icons.breakfast_dining,
    'icecream': Icons.icecream,
    'cake': Icons.cake,
    'local_bar': Icons.local_bar,
    'liquor': Icons.liquor,
    'coffee': Icons.coffee,
    'wine_bar': Icons.wine_bar,
    'ramen_dining': Icons.ramen_dining,

    // Transportation
    'directions_car': Icons.directions_car,
    'local_gas_station': Icons.local_gas_station,
    'local_taxi': Icons.local_taxi,
    'directions_bus': Icons.directions_bus,
    'directions_subway': Icons.directions_subway,
    'train': Icons.train,
    'flight': Icons.flight,
    'local_shipping': Icons.local_shipping,
    'two_wheeler': Icons.two_wheeler,
    'electric_car': Icons.electric_car,
    'airport_shuttle': Icons.airport_shuttle,
    'directions_bike': Icons.directions_bike,
    'directions_walk': Icons.directions_walk,
    'electric_scooter': Icons.electric_scooter,

    // Shopping
    'shopping_bag': Icons.shopping_bag,
    'shopping_cart': Icons.shopping_cart,
    'card_giftcard': Icons.card_giftcard,
    'store': Icons.store,
    'storefront': Icons.storefront,
    'local_mall': Icons.local_mall,
    'local_grocery_store': Icons.local_grocery_store,
    'local_convenience_store': Icons.local_convenience_store,
    'shopping_basket': Icons.shopping_basket,

    // Entertainment
    'movie': Icons.movie,
    'theaters': Icons.theaters,
    'sports_esports': Icons.sports_esports,
    'music_note': Icons.music_note,
    'headphones': Icons.headphones,
    'tv': Icons.tv,
    'videogame_asset': Icons.videogame_asset,
    'casino': Icons.casino,
    'attractions': Icons.attractions,
    'celebration': Icons.celebration,
    'party_mode': Icons.party_mode,

    // Bills & Utilities
    'receipt': Icons.receipt,
    'lightbulb': Icons.lightbulb,
    'water_drop': Icons.water_drop,
    'electrical_services': Icons.electrical_services,
    'wifi': Icons.wifi,
    'phone': Icons.phone,
    'smartphone': Icons.smartphone,
    'router': Icons.router,
    'cable': Icons.cable,
    'podcasts': Icons.podcasts,

    'whatshot': Icons.whatshot,
    'local_fire_department': Icons.local_fire_department,
    'flash_on': Icons.flash_on,
    'power': Icons.power,
    'bolt': Icons.bolt,
    // Health & Fitness
    'local_hospital': Icons.local_hospital,
    'medication': Icons.medication,
    'fitness_center': Icons.fitness_center,
    'sports_soccer': Icons.sports_soccer,
    'sports_basketball': Icons.sports_basketball,
    'sports_tennis': Icons.sports_tennis,
    'sports_cricket': Icons.sports_cricket,
    'sports_baseball': Icons.sports_baseball,
    'sports_golf': Icons.sports_golf,
    'pool': Icons.pool,
    'spa': Icons.spa,
    'self_improvement': Icons.self_improvement,
    'healing': Icons.healing,
    'favorite': Icons.favorite,
    'heart_broken': Icons.heart_broken,

    // Education
    'school': Icons.school,
    'book': Icons.book,
    'menu_book': Icons.menu_book,
    'library_books': Icons.library_books,
    'laptop': Icons.laptop,
    'computer': Icons.computer,
    'tablet': Icons.tablet,
    'science': Icons.science,
    'calculate': Icons.calculate,
    'edit': Icons.edit,
    'draw': Icons.draw,

    // Personal Care
    'brush': Icons.brush,
    'checkroom': Icons.checkroom,
    'face': Icons.face,
    'watch': Icons.watch,
    'cut': Icons.cut,
    'shower': Icons.shower,
    'dry_cleaning': Icons.dry_cleaning,
    'iron': Icons.iron,

    // Work & Business
    'work': Icons.work,
    'business': Icons.business,
    'business_center': Icons.business_center,
    'savings': Icons.savings,
    'account_balance': Icons.account_balance,
    'attach_money': Icons.attach_money,
    'credit_card': Icons.credit_card,
    'payment': Icons.payment,
    'local_atm': Icons.local_atm,
    'currency_exchange': Icons.currency_exchange,
    'paid': Icons.paid,
    'point_of_sale': Icons.point_of_sale,

    // Home & Living
    'home': Icons.home,
    'apartment': Icons.apartment,
    'bed': Icons.bed,
    'chair': Icons.chair,
    'weekend': Icons.weekend,
    'kitchen': Icons.kitchen,
    'microwave': Icons.microwave,
    'blender': Icons.blender,
    'countertops': Icons.countertops,
    'garage': Icons.garage,
    'house': Icons.house,
    'roofing': Icons.roofing,
    'yard': Icons.yard,

    // Pets & Family
    'pets': Icons.pets,
    'child_care': Icons.child_care,
    'child_friendly': Icons.child_friendly,
    'baby_changing_station': Icons.baby_changing_station,
    'stroller': Icons.stroller,

    // Travel & Leisure
    'hotel': Icons.hotel,
    'beach_access': Icons.beach_access,
    'luggage': Icons.luggage,
    'backpack': Icons.backpack,
    'hiking': Icons.hiking,
    'kayaking': Icons.kayaking,
    'sailing': Icons.sailing,
    'surfing': Icons.surfing,
    'snowboarding': Icons.snowboarding,
    'downhill_skiing': Icons.downhill_skiing,
    'landscape': Icons.landscape,
    'park': Icons.park,
    'forest': Icons.forest,

    // Technology
    'camera': Icons.camera,
    'camera_alt': Icons.camera_alt,
    'videocam': Icons.videocam,
    'keyboard': Icons.keyboard,
    'mouse': Icons.mouse,
    'print': Icons.print,
    'scanner': Icons.scanner,
    'headset': Icons.headset,
    'earbuds': Icons.earbuds,
    'speaker': Icons.speaker,
    'memory': Icons.memory,
    'devices': Icons.devices,

    // Miscellaneous
    'star': Icons.star,
    'favorite_border': Icons.favorite_border,
    'emoji_emotions': Icons.emoji_emotions,
    'mood': Icons.mood,
    'thumb_up': Icons.thumb_up,
    'emoji_events': Icons.emoji_events,
    'military_tech': Icons.military_tech,
    'verified': Icons.verified,
    'more_horiz': Icons.more_horiz,
    'category': Icons.category,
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
