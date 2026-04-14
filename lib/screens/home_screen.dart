import 'package:flutter/material.dart';
import 'clock_screen.dart';
import 'daily_screen.dart';
import 'weekly_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;

  static const _screens = [
    ClockScreen(),
    DailyScreen(),
    WeeklyScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E1A),
      body: IndexedStack(
        index: _tab,
        children: _screens,
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: const Color(0xFF111827),
        indicatorColor: const Color(0xFF4F8EF7).withValues(alpha: 0.2),
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.watch_outlined, color: Color(0xFF8899AA)),
            selectedIcon: Icon(Icons.watch, color: Color(0xFF4F8EF7)),
            label: 'Clock',
          ),
          NavigationDestination(
            icon: Icon(Icons.view_day_outlined, color: Color(0xFF8899AA)),
            selectedIcon: Icon(Icons.view_day, color: Color(0xFF4F8EF7)),
            label: 'Day',
          ),
          NavigationDestination(
            icon: Icon(Icons.view_week_outlined, color: Color(0xFF8899AA)),
            selectedIcon: Icon(Icons.view_week, color: Color(0xFF4F8EF7)),
            label: 'Week',
          ),
        ],
      ),
    );
  }
}
