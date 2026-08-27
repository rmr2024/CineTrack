import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/colors.dart';
import '../../core/constants/breakpoints.dart';
import '../../providers/theme_provider.dart';
import 'home_screen.dart';
import '../discovery/discovery_screen.dart';
import '../wishlist/wishlist_screen.dart';
import '../diary/diary_screen.dart';
import '../editlab/editlab_screen.dart';
import '../statistics/statistics_screen.dart';
import '../profile/profile_screen.dart';

class HomeShell extends StatefulWidget {
  final int initialTab;

  const HomeShell({super.key, this.initialTab = 0});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  late int _currentIndex;

  final _screens = const [
    HomeScreen(),
    DiscoveryScreen(),
    WishlistScreen(),
    DiaryScreen(),
    EditLabScreen(),
    StatisticsScreen(),
    ProfileScreen(),
  ];

  final _labels = const ['Home', 'Discover', 'Wishlist', 'Diary', 'Edit Lab', 'Stats', 'Profile'];

  final _icons = const [
    Icons.home_rounded,
    Icons.explore_rounded,
    Icons.favorite_rounded,
    Icons.book_rounded,
    Icons.brush_rounded,
    Icons.bar_chart_rounded,
    Icons.person_rounded,
  ];

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialTab;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDark;
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = Breakpoints.isDesktop(screenWidth);

    return Scaffold(
      body: Row(
        children: [
          if (isDesktop)
            _buildNavigationRail(isDark),
          Expanded(
            child: IndexedStack(
              index: _currentIndex,
              children: _screens,
            ),
          ),
        ],
      ),
      bottomNavigationBar: isDesktop
          ? null
          : _buildBottomNavBar(isDark),
    );
  }

  Widget _buildBottomNavBar(bool isDark) {
    return Container(
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: isDark ? AppColors.hairline : AppColors.lightHairline,
            width: 0.5,
          ),
        ),
      ),
      child: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        items: List.generate(
          _labels.length,
          (i) => BottomNavigationBarItem(
            icon: Icon(_icons[i]),
            label: _labels[i],
          ),
        ),
      ),
    );
  }

  Widget _buildNavigationRail(bool isDark) {
    return NavigationRail(
      selectedIndex: _currentIndex,
      onDestinationSelected: (index) => setState(() => _currentIndex = index),
      labelType: NavigationRailLabelType.all,
      backgroundColor: isDark ? AppColors.surface : AppColors.lightSurface,
      selectedIconTheme: const IconThemeData(color: AppColors.accentRed),
      unselectedIconTheme: IconThemeData(
        color: isDark ? AppColors.textSecondary : AppColors.lightTextSecondary,
      ),
      selectedLabelTextStyle: const TextStyle(
        color: AppColors.accentRed,
        fontSize: 11,
        fontWeight: FontWeight.w600,
      ),
      unselectedLabelTextStyle: TextStyle(
        color: isDark ? AppColors.textSecondary : AppColors.lightTextSecondary,
        fontSize: 11,
        fontWeight: FontWeight.w500,
      ),
      leading: const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Icon(
          Icons.movie_filter_rounded,
          color: AppColors.accentRed,
          size: 28,
        ),
      ),
      destinations: List.generate(
        _labels.length,
        (i) => NavigationRailDestination(
          icon: Icon(_icons[i]),
          label: Text(_labels[i]),
        ),
      ),
    );
  }
}
