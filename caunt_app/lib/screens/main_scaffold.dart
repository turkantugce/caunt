// lib/screens/main_scaffold.dart
import 'package:flutter/material.dart';
import 'calendar.dart';
import 'settings_screen.dart';
import '../main.dart';
import 'package:ionicons/ionicons.dart';

class MainScaffold extends StatefulWidget {
  const MainScaffold({super.key});

  @override
  State<MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends State<MainScaffold> {
  int _selectedIndex = 0;
  final _pages = [
    const HomeContent(),
    const CalendarScreen(),
    const SettingsScreen(),
  ];

  void _selectIndex(int i) {
    setState(() {
      _selectedIndex = i;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_selectedIndex],
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Ionicons.home_outline, size: 28),
        onPressed: () => _selectIndex(0),
      ),
      bottomNavigationBar: BottomAppBar(
        color: Colors.black,
        shape: const CircularNotchedRectangle(),
        notchMargin: 6,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                tooltip: 'Takvim',
                icon: Icon(
                  Ionicons.calendar_outline,
                  color: _selectedIndex == 1 ? Colors.white : Colors.white70,
                  size: 26,
                ),
                onPressed: () => _selectIndex(1),
              ),
              IconButton(
                tooltip: 'Ayarlar',
                icon: Icon(
                  Ionicons.settings_outline,
                  color: _selectedIndex == 2 ? Colors.white : Colors.white70,
                  size: 26,
                ),
                onPressed: () => _selectIndex(2),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
