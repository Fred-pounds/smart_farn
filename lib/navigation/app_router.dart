import 'package:flutter/material.dart';
import '../features/auth/screens/login_screen.dart';
import '../features/auth/screens/signup_screen.dart';
import '../features/farm_management/screens/add_farm_screen.dart';
import 'bottom_nav.dart';

class AppRouter {
  static const String login = '/login';
  static const String signup = '/signup';
  static const String addFarm = '/add-farm';

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case login:
        return MaterialPageRoute(builder: (_) => const LoginScreen());
      case signup:
        return MaterialPageRoute(builder: (_) => const SignupScreen());
      case addFarm:
        return MaterialPageRoute(builder: (_) => const AddFarmScreen());
      default:
        return MaterialPageRoute(builder: (_) => const BottomNav());
    }
  }
}
