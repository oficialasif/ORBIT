import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/providers/navigation_provider.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'home_screen.dart';
import 'category_explorer_screen.dart';
import '../../chat/screens/chat_list_screen.dart';
import '../../management/screens/profile_screen.dart';
import '../../selling_studio/screens/create_listing_screen.dart';

class MainScreen extends ConsumerStatefulWidget {
  const MainScreen({super.key});

  @override
  ConsumerState<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends ConsumerState<MainScreen> {
  final ScrollController _homeScrollController = ScrollController();
  late final PageController _pageController;

  late final List<Widget> _screens = [
    HomeScreen(scrollController: _homeScrollController),
    const CategoryExplorerScreen(),
    const CreateListingScreen(isMainTab: true), // Embedded Add Product Screen
    const ChatListScreen(),
    const ProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    // Initialize PageController with current index from provider to restore state if rebuilt
    final initialIndex = ref.read(navigationProvider);
    _pageController = PageController(initialPage: initialIndex);
  }
  
  @override
  void dispose() {
    _homeScrollController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  void _onItemTapped(int index) {
    // Index 2 (Add) is now a tab, so we don't intercept it anymore.
    // It will fall through to standard page switching logic.
    /* 
    if (index == 2) {
      // Old Modal Logic Removed
       return;
    }
    */
    
    final currentIndex = ref.read(navigationProvider);
    // Scroll to Top Logic for Home
    if (index == 0 && currentIndex == 0) {
      if (_homeScrollController.hasClients) {
        _homeScrollController.animateTo(
          0, 
          duration: const Duration(milliseconds: 500), 
          curve: Curves.easeInOut,
        );
      }
    }

    ref.read(navigationProvider.notifier).setIndex(index);
    _pageController.animateToPage(
      index, 
      duration: const Duration(milliseconds: 300), 
      curve: Curves.easeInOut,
    );
  }
  
  void _onPageChanged(int index) {
      ref.read(navigationProvider.notifier).setIndex(index);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final currentIndex = ref.watch(navigationProvider);

    // Sync PageView if provider changes externally
    ref.listen(navigationProvider, (previous, next) {
       if (_pageController.hasClients && _pageController.page?.round() != next) {
         _pageController.jumpToPage(next);
       }
    });

    return Scaffold(
      body: PageView(
        controller: _pageController,
        physics: const BouncingScrollPhysics(), // Or ClampingScrollPhysics if strict slide is preferred
        onPageChanged: _onPageChanged,
        children: _screens,
      ),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.textSecondary,
        currentIndex: currentIndex,
        showUnselectedLabels: true,
        onTap: _onItemTapped,
        items: [
          BottomNavigationBarItem(
            icon: const Icon(Icons.home_filled),
            label: l10n.navHome,
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.grid_view_rounded),
            label: l10n.navCategory,
          ),
          // Add Button (Center)
          BottomNavigationBarItem(
             icon: Container(
               padding: const EdgeInsets.all(12),
               decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(12),
               ),
               child: const Icon(Icons.add, color: Colors.white),
             ),
             label: '', 
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.chat_bubble_outline_rounded),
             label: l10n.navChat,
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.person_outline_rounded),
             label: l10n.navProfile,
          ),
        ],
      ),
    );
  }
}
