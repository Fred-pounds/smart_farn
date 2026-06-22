import 'package:flutter/material.dart';
import '../core/constants/app_strings.dart';
import '../features/dashboard/screens/dashboard_screen.dart';
import '../features/disease_detection/screens/disease_detection_screen.dart';
import '../features/farm_management/screens/farm_list_screen.dart';
import '../features/weather/screens/weather_screen.dart';

class BottomNav extends StatefulWidget {
  const BottomNav({super.key});

  @override
  State<BottomNav> createState() => _BottomNavState();
}

class _BottomNavState extends State<BottomNav> {
  int _currentIndex = 0;

  final List<Widget> _screens = const [
    DashboardScreen(),
    DiseaseDetectionScreen(),
    WeatherScreen(),
    FarmListScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_outlined),
            label: AppStrings.dashboard,
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.local_florist_outlined),
            label: AppStrings.diseaseDetection,
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.cloud_outlined),
            label: AppStrings.weather,
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.agriculture_outlined),
            label: AppStrings.farms,
          ),
        ],
      ),
    );
  }
}
