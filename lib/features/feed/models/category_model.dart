import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

class Category {
  final String id;
  final List<String> childIds;
  final String Function(AppLocalizations) nameBuilder;
  final String? subtitle;
  final IconData icon;
  final Color? color;
  final Color? iconColor;
  final int itemCount;

  const Category({
    required this.id,
    this.childIds = const [],
    required this.nameBuilder,
    this.subtitle,
    required this.icon,
    this.color,
    this.iconColor,
    required this.itemCount,
  });

  List<String> get effectiveIds => childIds.isEmpty ? [id] : childIds;

  static List<Category> getPopularCategories(AppLocalizations l10n) {
    return [
      Category(
        id: 'fashion',
        childIds: const ['fashion', 'men', 'women', 'kids', 'beauty'],
        nameBuilder: (l) => l.catFashion,
        subtitle: 'Fashion & Clothing',
        icon: Icons.checkroom_rounded,
        color: const Color(0xFFFCE4EC), // Pinkish
        iconColor: const Color(0xFFE91E63),
        itemCount: 2580,
      ),
      Category(
        id: 'electronics',
        childIds: const ['electronics', 'mobile', 'computer', 'accessories'],
        nameBuilder: (l) => l.catElectronics,
        subtitle: 'Electronics',
        icon: Icons.smartphone_rounded,
        color: const Color(0xFFE3F2FD), // Blueish
        iconColor: const Color(0xFF2196F3),
        itemCount: 1850,
      ),
      Category(
        id: 'furniture',
        childIds: const ['furniture', 'living', 'bedroom'],
        nameBuilder: (l) => l.catFurniture,
        subtitle: 'Furniture',
        icon: Icons.chair_rounded,
        color: const Color(0xFFFFF3E0), // Orangeish
        iconColor: const Color(0xFFFF9800),
        itemCount: 950,
      ),
      Category(
        id: 'home',
        childIds: const ['home', 'kitchen', 'decor'],
        nameBuilder: (l) => l.catHomeLiving,
        subtitle: 'Home & Living',
        icon: Icons.home_rounded,
        color: const Color(0xFFE8F5E9), // Greenish
        iconColor: const Color(0xFF4CAF50),
        itemCount: 850,
      ),
    ];
  }

  static List<Category> getAllCategories(AppLocalizations l10n) {
    return [
      Category(
        id: 'men',
        nameBuilder: (l) => l.catMenFashion,
        subtitle: "Men's Fashion",
        icon: Icons.male_rounded,
        color: const Color(0xFFE8EAF6),
        iconColor: const Color(0xFF3F51B5),
        itemCount: 85,
      ),
      Category(
        id: 'women',
        nameBuilder: (l) => l.catWomenFashion,
        subtitle: "Women's Fashion",
        icon: Icons.female_rounded,
        color: const Color(0xFFFCE4EC),
        iconColor: const Color(0xFFE91E63),
        itemCount: 155,
      ),
      Category(
        id: 'kids',
        nameBuilder: (l) => l.catKids,
        subtitle: "Kids & Baby",
        icon: Icons.child_friendly_rounded,
        color: const Color(0xFFF3E5F5),
        iconColor: const Color(0xFF9C27B0),
        itemCount: 45,
      ),
      Category(
        id: 'mobile',
        nameBuilder: (l) => l.catMobiles,
        subtitle: "Mobile Phones",
        icon: Icons.smartphone_rounded,
        color: const Color(0xFFE3F2FD),
        iconColor: const Color(0xFF2196F3),
        itemCount: 128,
      ),
      Category(
        id: 'computer',
        nameBuilder: (l) => l.catComputers,
        subtitle: "Computers & Laptops",
        icon: Icons.computer_rounded,
        color: const Color(0xFFE0F7FA),
        iconColor: const Color(0xFF00BCD4),
        itemCount: 56,
      ),
       Category(
        id: 'accessories',
        nameBuilder: (l) => l.catAccessories,
        subtitle: "Accessories",
        icon: Icons.headset_rounded,
        color: const Color(0xFFFFF3E0),
        iconColor: const Color(0xFFFF9800),
        itemCount: 73,
      ),
       Category(
        id: 'living',
        nameBuilder: (l) => l.catLivingRoom,
        subtitle: "Living Room",
        icon: Icons.weekend_rounded,
        color: const Color(0xFFE0F2F1),
        iconColor: const Color(0xFF009688),
        itemCount: 65,
      ),
       Category(
        id: 'bedroom',
        nameBuilder: (l) => l.catBedroom,
        subtitle: "Bedroom",
        icon: Icons.bed_rounded,
        color: const Color(0xFFEDE7F6),
        iconColor: const Color(0xFF673AB7),
        itemCount: 52,
      ),
       Category(
        id: 'kitchen',
        nameBuilder: (l) => l.catKitchen,
        subtitle: "Kitchen & Dining",
        icon: Icons.kitchen_rounded,
        color: const Color(0xFFFFEBEE),
        iconColor: const Color(0xFFF44336),
        itemCount: 78,
      ),
       Category(
        id: 'decor',
        nameBuilder: (l) => l.catHomeDecor,
        subtitle: "Home Decor",
        icon: Icons.light_rounded,
        color: const Color(0xFFF9FBE7),
        iconColor: const Color(0xFF8BC34A),
        itemCount: 29,
      ),
       Category(
        id: 'books',
        nameBuilder: (l) => l.catBooks,
        subtitle: "Books & Stationery",
        icon: Icons.menu_book_rounded,
        color: const Color(0xFFFFF8E1),
        iconColor: const Color(0xFFFFC107),
        itemCount: 45,
      ),
       Category(
        id: 'sports',
        nameBuilder: (l) => l.catSports,
        subtitle: "Sports & Fitness",
        icon: Icons.sports_soccer_rounded,
        color: const Color(0xFFE8F5E9),
        iconColor: const Color(0xFF4CAF50),
        itemCount: 99,
      ),
       Category(
        id: 'beauty',
        nameBuilder: (l) => l.catBeauty,
        subtitle: "Beauty & Personal Care",
        icon: Icons.face_retouching_natural_rounded,
        color: const Color(0xFFFFEBEE),
        iconColor: const Color(0xFFE91E63),
        itemCount: 56,
      ),
       Category(
        id: 'toys',
        nameBuilder: (l) => l.catToys,
        subtitle: "Toys & Games",
        icon: Icons.videogame_asset_rounded,
        color: const Color(0xFFF3E5F5),
        iconColor: const Color(0xFF9C27B0),
        itemCount: 27,
      ),
      Category(
        id: 'others',
        nameBuilder: (l) => l.catOthers,
        subtitle: "Others",
        icon: Icons.more_horiz_rounded,
        color: const Color(0xFFECEFF1),
        iconColor: const Color(0xFF607D8B),
        itemCount: 55,
      ),
    ];
  }
}
